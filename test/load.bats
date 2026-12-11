#!/usr/bin/env bats
# Loading the plugin, and falling back to the builtin cd.

load test_helper

@test "loading creates ENHANCD_DIR and the log file" {
  make_dirs a
  run_cd a
  [[ -f ${ENHANCD_DIR}/enhancd.log ]]
}

@test "loading prints nothing" {
  known_bug zsh "compdef is called before compinit (#205)"
  known_bug fish "a single candidate reaches cd with an extra empty argument (#221)"
  make_dirs a
  seed_log "${HOME}/a"
  run_cd a
  assert_status 0
  assert_stderr_empty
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
  known_bug fish "hangs in _enhancd_helper_parse_filter_string"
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
