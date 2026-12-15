# Tests

The tests come in two kinds:

- Behavior tests (`cd.bats`, `history.bats` and the like) run enhancd the
  way a user does: each one starts a real shell, loads the plugin and types
  `cd ...`. They check only what a user can see: where the shell ends up,
  what the interactive filter is offered, what is printed, and what is
  written to the log. They do not call internal functions, so they keep
  working when the implementation is replaced.
- Tests of the awk core (`core.bats`, `unit.bats`) call
  `functions/enhancd/lib/enhancd.awk` directly, without a shell around it,
  on each awk enhancd supports. See [The awk core](#the-awk-core).

## Running

Requires [bats](https://github.com/bats-core/bats-core) 1.7 or later, and
[mise](https://mise.jdx.dev) for the task.

```console
$ mise run test                # bash, zsh and fish
$ mise run test zsh
$ TEST_SHELL=/bin/bash bats test/cd.bats
$ TEST_AWK=mawk bats test      # without gawk, with mawk as awk
$ bats test/unit.bats test/core.bats   # the awk core only
$ mise run coverage -v         # which statements of the awk core the tests run
```

## How a test runs

- HOME, `ENHANCD_DIR` and the XDG dirs point into a sandbox per test, and the
  shell gets a clean environment, so your own settings are not read.
- PATH holds only the tools enhancd needs. The filter is
  `test/bin/enhancd-test-filter`: it records what it is offered and picks
  the line chosen by `ENHANCD_TEST_PICK` (a line number, `match:<text>`, or
  `none` to cancel).
- fish is run as a user would have it: the plugin is installed in one fish,
  settings are saved as universal variables, and the command runs in a new one.

## Known bugs

A test states how enhancd should behave. Where it does not yet, the test
starts with `known_bug <shells...> "<reason>"` and is skipped on those
shells. When a fix lands, remove that line.

To see which known bugs still fail:

```console
$ RUN_KNOWN_BUGS=1 mise run test
```

## The awk core

`enhancd.awk` is tested at two levels:

- `core.bats` runs it as the shell does, `awk -f enhancd.awk -- <mode> ...`,
  and compares what it prints and writes. Use it for what a mode prints,
  and for the modes that read stdin (`narrow`, `update`).
- `unit.bats` calls its functions one by one. Each file in `test/awk` is
  run together with the core:

  ```console
  $ awk -f test/awk/assert.awk -f test/awk/search_test.awk -f functions/enhancd/lib/enhancd.awk
  ```

  awk reads the files as one program, so the test file can call any
  function of the core. Its `BEGIN` runs before the core's `BEGIN` and ends
  with `exit t_done()`, so the core never runs a mode. The helpers are in
  [awk/assert.awk](awk/assert.awk): `t_eq`, `t_true`, `t_false`, `t_join`
  and `t_file`. Settings are given by assigning to `ENVIRON`.

To add a test file, write `test/awk/<name>_test.awk` and add a `@test` that
calls `unit <name>` to `unit.bats`.

`TEST_AWK` picks the awk for both, as for the behavior tests. CI runs them
on gawk, mawk and macOS awk, and the whole suite on Alpine, where awk is
BusyBox awk. Write the tests in POSIX awk, as the core is.

`mise run coverage` runs the tests on gawk with `--profile` and tells, per
function, how many statements of the core ran; `-v` lists those that never
ran. It runs `unit.bats` and `core.bats` by default; give other bats files
to see what they reach.

The reasons behind this layout, and the pitfalls of testing awk across
implementations, are in [docs/guides/testing-awk.md](../docs/guides/testing-awk.md).
