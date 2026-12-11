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
  known_bug bash zsh "cd . returns nothing (#216)"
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
