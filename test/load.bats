#!/usr/bin/env bats
# Loading the plugin, and falling back to the builtin cd.

load test_helper

@test "loading creates ENHANCD_DIR and the log file" {
  make_dirs a
  run_cd a
  [[ -f ${ENHANCD_DIR}/enhancd.log ]]
}

@test "loading prints nothing" {
  make_dirs a
  seed_log "${HOME}/a"
  run_cd a
  assert_status 0
  assert_stderr_empty
}

@test "zsh completes cd as cd when compinit runs before loading" {
  only_on zsh
  CD_CMD='autoload -Uz compinit && compinit -u -D && source "$REPO_ROOT/init.sh" && print -r -- "${_comps[__enhancd::cd]}" >"$ENHANCD_TEST_STATE/comp"; true'
  run_cd
  assert_status 0
  assert_stderr_empty
  [[ $(cat "${STATE}/comp") == _cd ]] || _fail "no completion for cd" "$(cat "${STATE}/comp")"
}

@test "zsh completes cd as cd when compinit runs after loading" {
  only_on zsh
  # what a prompt does after .zshrc: run the precmd hooks
  CD_CMD='autoload -Uz compinit && compinit -u -D && for f in $precmd_functions; do $f; done && print -r -- "${_comps[__enhancd::cd]}" >"$ENHANCD_TEST_STATE/comp"; true'
  run_cd
  assert_status 0
  assert_stderr_empty
  [[ $(cat "${STATE}/comp") == _cd ]] || _fail "no completion for cd" "$(cat "${STATE}/comp")"
}

@test "zsh finds its files through ZERO when a plugin manager loads a copy" {
  only_on zsh
  CD_CMD='print -r -- "$(<$REPO_ROOT/init.sh)" >"$ENHANCD_TEST_STATE/copy.zsh" && ZERO="$REPO_ROOT/init.sh" && source "$ENHANCD_TEST_STATE/copy.zsh" && print -r -- "$ENHANCD_ROOT" >"$ENHANCD_TEST_STATE/root"; true'
  run_cd
  assert_status 0
  assert_stderr_empty
  [[ $(cat "${STATE}/root") == "${REPO_ROOT}" ]] || _fail "ENHANCD_ROOT is not the repository" "$(cat "${STATE}/root")"
}

@test "cd acts as the builtin cd while the log is empty" {
  make_dirs a
  run_cd a
  assert_status 0
  assert_pwd "${HOME}/a"
  assert_filter_not_called
}

@test "cd with no argument goes HOME while the log is empty" {
  make_dirs a
  START_DIR="${HOME}/a"
  run_cd
  assert_pwd "${HOME}"
  assert_filter_not_called
}

@test "cd acts as the builtin cd when no filter in ENHANCD_FILTER is installed" {
  make_dirs a b
  seed_log "${HOME}/a" "${HOME}/b"
  export ENHANCD_FILTER="no-such-filter:another-missing-one"
  START_DIR="${HOME}/a"
  run_cd
  assert_pwd "${HOME}"
  START_DIR="${HOME}"
  run_cd b
  assert_pwd "${HOME}/b"
}

@test "ENHANCD_FILTER uses the first installed command in the list" {
  make_dirs a b
  seed_log "${HOME}/a" "${HOME}/b"
  export ENHANCD_FILTER="no-such-filter:enhancd-test-filter"
  run_cd
  assert_candidates "${HOME}" "${HOME}/b" "${HOME}/a"
}

@test "ENHANCD_COMMAND sets the name of the command" {
  make_dirs a b
  seed_log "${HOME}/a" "${HOME}/b"
  export ENHANCD_COMMAND=ecd
  CD_CMD=ecd
  run_cd
  assert_candidates "${HOME}" "${HOME}/b" "${HOME}/a"

  CD_CMD=cd
  START_DIR="${HOME}/a"
  run_cd
  assert_pwd "${HOME}"
  assert_filter_not_called
}
