# Behavior tests

These tests run enhancd the way a user does: each one starts a real shell,
loads the plugin and types `cd ...`. They check only what a user can see:
where the shell ends up, what the interactive filter is offered, what is
printed, and what is written to the log. They do not call internal
functions, so they keep working when the implementation is replaced.

## Running

Requires [bats](https://github.com/bats-core/bats-core) 1.7 or later, and
[mise](https://mise.jdx.dev) for the task.

```console
$ mise run test                # bash, zsh and fish
$ mise run test zsh
$ TEST_SHELL=/bin/bash bats test/cd.bats
$ TEST_AWK=mawk bats test      # without gawk, with mawk as awk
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
