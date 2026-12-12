#!/usr/bin/env bats
# ENHANCD_USE_ABBREV and piping.

load test_helper

@test "ENHANCD_USE_ABBREV shows HOME as ~ in the filter" {
  make_dirs a b
  seed_log "${HOME}/a" "${HOME}/b"
  export ENHANCD_USE_ABBREV=true
  export ENHANCD_TEST_PICK=2
  run_cd
  assert_status 0
  assert_candidates "~" "~/b" "~/a"
  assert_pwd "${HOME}/b"
}

@test "cd . works with ENHANCD_USE_ABBREV" {
  make_dirs proj/src proj/docs
  seed_log "${HOME}/proj"
  export ENHANCD_USE_ABBREV=true
  export ENHANCD_TEST_PICK=match:src
  START_DIR="${HOME}/proj"
  run_cd .
  assert_pwd "${HOME}/proj/src"
}

@test "a path piped to cd is visited" {
  only_on zsh
  make_dirs a b
  seed_log "${HOME}/a"
  CD_STDIN="${HOME}/b"
  run_cd
  assert_status 0
  assert_pwd "${HOME}/b"
  assert_filter_not_called
}

@test "paths piped to cd are offered in the filter" {
  only_on zsh
  make_dirs a b c
  seed_log "${HOME}/a"
  CD_STDIN="$(printf '%s\n' "${HOME}/b" "${HOME}/c")"
  export ENHANCD_TEST_PICK=2
  run_cd
  assert_candidates "${HOME}/b" "${HOME}/c"
  assert_pwd "${HOME}/c"
}

@test "ENHANCD_ARG_HOME offers HOME and the log, as cd with no argument does" {
  make_dirs a b
  seed_log "${HOME}/a" "${HOME}/b"
  export ENHANCD_ARG_HOME=@
  START_DIR="${HOME}/a"
  run_cd @
  assert_candidates "${HOME}" "${HOME}/b"
}

@test "ENHANCD_ENABLE_HOME=false makes cd with no argument go HOME" {
  make_dirs a b
  seed_log "${HOME}/a" "${HOME}/b"
  export ENHANCD_ENABLE_HOME=false
  START_DIR="${HOME}/a"
  run_cd
  assert_status 0
  assert_pwd "${HOME}"
  assert_filter_not_called
}

@test "cd -- searches the log for a name starting with -" {
  make_dirs a -b
  seed_log "${HOME}/a" "${HOME}/-b"
  START_DIR="${HOME}/a"
  run_cd -- -b
  assert_status 0
  assert_pwd "${HOME}/-b"
}

@test "a flag of the builtin cd and a name to search the log" {
  only_on bash zsh
  make_dirs a real
  ln -s "${HOME}/real" "${HOME}/link"
  seed_log "${HOME}/a" "${HOME}/link"
  START_DIR="${HOME}/a"
  run_cd -P lin
  assert_status 0
  assert_pwd "${HOME}/real"
}

@test "two arguments go to the builtin cd as they are" {
  only_on zsh
  # zsh replaces the first match in the whole path, temp dir included, so
  # the names have a character that a random temp dir name does not have
  make_dirs old-dir/a new-dir/a
  seed_log "${HOME}/old-dir/a"
  START_DIR="${HOME}/old-dir/a"
  run_cd old-dir new-dir
  assert_status 0
  assert_pwd "${HOME}/new-dir/a"
  assert_filter_not_called
}

@test "with ENHANCD_ARG_HOME set, cd with no argument goes HOME" {
  make_dirs a b
  seed_log "${HOME}/a" "${HOME}/b"
  export ENHANCD_ARG_HOME=@
  START_DIR="${HOME}/a"
  run_cd
  assert_status 0
  assert_pwd "${HOME}"
  assert_filter_not_called
}
