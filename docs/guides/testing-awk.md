# Testing awk

The core of enhancd is one awk program, `functions/enhancd/lib/enhancd.awk`,
shared by bash, zsh and fish. It has to behave the same on gawk, mawk,
macOS awk (the one true awk) and BusyBox awk. This guide describes how it
is tested, why it is tested that way, and the traps found on the way. The
technique is not specific to enhancd: it fits any awk program of more than
a few lines.

## What others do

There is no standard way to test awk, and no maintained unit test framework
for it. What exists:

- The awk implementations test themselves with golden files. gawk keeps,
  for a test `foo`, the program `foo.awk`, its input `foo.in` and the
  expected output `foo.ok`, and compares the actual output with `foo.ok`.
  The one true awk has `.in` and `.ok` pairs in its `testdir`, mawk compares
  with `cmp`, and BusyBox and Toybox give each case its command, input and
  expected output in one line of a shell script.
- Projects that ship awk test it from the outside, with bats or a shell
  script, the same way (Exercism's awk track is one).
- A few assert libraries exist: the gawk manual has an `assert()` function,
  and there are small libraries such as `assert.awk`. They are loaded with
  gawk's `@include`, so they work on gawk only.

So the common way is black-box: run the program, compare what it prints.
enhancd does that, and adds a way to call single functions that works on
every awk.

## Two levels

| Level | File | Calls | Good for |
|---|---|---|---|
| Mode | `test/core.bats` | `awk -f enhancd.awk -- <mode> ...` | what a mode prints and writes; modes that read stdin |
| Function | `test/unit.bats`, `test/awk/*_test.awk` | one function of the core | functions that return their result, with many edge cases |

The behavior tests (`test/cd.bats` and the others) sit above both: they type
`cd` in a real shell. They reach about 90% of the statements of the core,
but they tell only that something a user sees went wrong, not which
function. The two levels here pin down each part of the core.

### Mode level

The core is run as the shells run it, and its output is compared as a
whole. The output of `args` is line based: an action, the flags, then the
values, and an empty line is a value too. Command substitution drops the
last newlines, so the test puts the exit status after the output, which
keeps them and is checked as well:

```bash
output="$(core args bash /a/b /old "${config}" /none/1 /none/2 "$@" </dev/null; echo ".$?")"
status="${output##*.}"
output="${output%.*}"
[[ ${status} -eq 0 ]]
[[ ${output} == $'pick\n\nhome\n\n' ]]
```

### Function level

awk reads every `-f` file into one program, and the functions of one file
can be called from another. The `BEGIN` rules run in the order of the
files, and `exit` in a `BEGIN` stops the ones after it. So a test file put
before the program can call its functions, then stop before the program's
own `BEGIN` runs:

```console
$ awk -f test/awk/assert.awk -f test/awk/search_test.awk -f functions/enhancd/lib/enhancd.awk
```

```awk
BEGIN {
  t_true("similar: typo", similar("enhancd", "enhnacd"))
  t_eq("distance: kitten", distance("kitten", "sitting", 6, 7, 100), 3)
  exit t_done()
}
```

The program needs no change for this. It only needs to keep its work in
functions and do nothing in `BEGIN` but dispatch, which enhancd.awk does.
If a test file forgets `exit t_done()`, the program's `BEGIN` runs with no
mode and fails, so the mistake does not pass silently.

The helpers in `test/awk/assert.awk` are a few lines each: `t_eq`,
`t_true`, `t_false`, `t_join` (to compare an array as one string),
`t_file` (to write a fixture) and `t_done`. A failure prints the name of
the assertion with what it got and what it wanted, and `t_done` returns 1,
which bats reports with that output. Since the helpers print nothing else,
`unit.bats` also fails a test file that prints anything when it passes:
that output came from the program, as when `condition_ok` lets the output
of a condition through.

Settings reach the core through `ENVIRON`, and a test can assign to it:

```awk
ENVIRON["ENHANCD_USE_ABBREV"] = "true"
t_eq("abbrev: under home", abbrev("/h/u/src", "/h/u"), "~/src")
delete ENVIRON["ENHANCD_USE_ABBREV"]
```

This changes what the program reads, not the environment of the commands
it starts.

A function may read files or run commands (`log_dirs`, `walk_dirs`,
`condition_ok`): the test writes its fixtures under `T_TMP`, or bats makes
them before it runs the file. What a function prints, though, cannot be
caught inside awk, and stdin is the test's own, so the functions that print
and the modes that read stdin are left to the mode level.

## Traps

Each of these broke a test on one awk while it passed on the others.

- Do not compare strings with `==`. macOS awk compares strings by
  collation, and in a UTF-8 locale many different characters are equal to
  it (`"/x/日本" == "/x/語"` is true). The core compares with `same()`,
  and `t_eq` compares the same way, by length and `index()`.
- Do not pass an unused variable to one function in the same expression as
  a call that fills it as an array:

  ```awk
  t_eq("flags", t_join(f, builtin_flags("zsh", f, d)), "-q|-s|-L|-P")   # empty on macOS awk
  n = builtin_flags("zsh", f, d)
  t_eq("flags", t_join(f, n), "-q|-s|-L|-P")                            # fine everywhere
  ```

  macOS awk passed `f` to `t_join` as an empty value, while gawk and mawk
  passed the filled array.
- Every name outside the parameters of a function is global, and the test
  shares one namespace with the program. Prefix the helpers (`t_`) and
  their state (`T_`), and keep the program's own globals few (enhancd.awk
  has one, `mode`). Built-in names such as `log`, `index` or `close` cannot
  be variables.
- Do not use a path as a regular expression. A temporary directory can
  hold `.` or `+`. Strip a prefix with `substr()` and `length()` instead of
  `sub()`.
- `length()` counts characters on gawk in a UTF-8 locale, and bytes on the
  others or in the C locale. The tests run in the C locale (`env -i`), and
  an expectation that depends on it is written in terms of `length()`.
- `env -i` clears `PATH` too. A function that runs `find` or `sh` through
  `system()` or a pipe needs `PATH` passed on.

## Running on each awk

`TEST_AWK` picks the awk, for these tests and for the behavior tests:

```console
$ TEST_AWK=mawk bats test/unit.bats test/core.bats
$ TEST_AWK=awk bats test/unit.bats test/core.bats     # macOS awk on a Mac
```

CI runs them on gawk, mawk and macOS awk, and runs the whole suite on
Alpine on bash. Alpine's awk is BusyBox awk, there is no gawk, and the
tools around it (find, xargs, sh) are BusyBox too, as for the users there.
The job runs in a container, which also works locally:

```console
$ docker run --rm -v "$PWD:/r" -w /r -e TEST_SHELL=bash alpine:3.22 \
    sh -c 'apk add --no-cache bash bats-core >/dev/null && bats test'
```

The function level alone would not be enough there. BusyBox awk once
returned no candidates at all, because it does not read stdin through
`getline < "-"` (fixed in c39c6cc). With that change undone, the job fails
40 tests, 8 of them in `core.bats`, and none in `unit.bats`: the bug is in
how a mode reads stdin, which only the mode level and the behavior tests
run.

## Coverage

gawk can profile a program: `gawk --profile=FILE` writes the program back
out, pretty-printed, with the number of times each statement ran in front
of it, and nothing in front of a statement that never ran. Every run prints
the functions the same way, so the profiles of many runs line up statement
by statement and can be summed.

`mise run coverage` (`test/coverage.sh`) does that. It runs the tests with a
`gawk` wrapper as `TEST_AWK`, which adds `--profile` with a new file each
time enhancd.awk is run, then sums the profiles per function:

```console
$ mise run coverage -v
update              54/54  100.0%
narrow              43/43  100.0%
...
total              422/422 100.0%
```

Limits:

- It counts statements, not branches: a condition that is always true still
  counts as run.
- It measures gawk only. Code that behaves differently on another awk is
  covered by running the tests there, not by this number.

Before the function level was added, the mode level ran 140 of the 422
statements of enhancd.awk (33%), and `args`, the fuzzy search and the
options of `config.ltsv` not at all. With it, every statement runs, on a
test that checks its result.
