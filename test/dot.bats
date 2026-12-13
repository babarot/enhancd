#!/usr/bin/env bats
# cd .. (parent dirs) and cd . (sub dirs).

load test_helper

# parents_of prints the parents of a path, nearest first, ending with /.
parents_of() {
  local d="$1"
  while [[ ${d} != / ]]; do
    d="$(dirname "${d}")"
    echo "${d}"
  done
}

@test "cd .. offers every parent dir, nearest first" {
  make_dirs a/b/c
  seed_log "${HOME}/a"
  START_DIR="${HOME}/a/b/c"
  run_cd ..
  assert_status 0
  [[ $(candidates) == "$(parents_of "${START_DIR}")" ]] ||
    _fail "unexpected candidates" "$(candidates)"
}

@test "cd .. goes to the parent dir picked in the filter" {
  make_dirs a/b/c
  seed_log "${HOME}/a"
  START_DIR="${HOME}/a/b/c"
  export ENHANCD_TEST_PICK=2
  run_cd ..
  assert_pwd "${HOME}/a"
}

@test "ENHANCD_ENABLE_DOUBLE_DOT=false makes cd .. go up one dir" {
  make_dirs a/b/c
  seed_log "${HOME}/a"
  export ENHANCD_ENABLE_DOUBLE_DOT=false
  START_DIR="${HOME}/a/b/c"
  run_cd ..
  assert_pwd "${HOME}/a/b"
  assert_filter_not_called
}

@test "ENHANCD_ARG_DOUBLE_DOT moves the parent list to another argument" {
  make_dirs a/b/c
  seed_log "${HOME}/a"
  export ENHANCD_ARG_DOUBLE_DOT=...
  START_DIR="${HOME}/a/b/c"
  export ENHANCD_TEST_PICK=2
  run_cd ...
  assert_pwd "${HOME}/a"

  run_cd ..
  assert_pwd "${HOME}/a/b"
  assert_filter_not_called
}

@test "cd . offers the sub dirs, recursively, without hidden ones" {
  make_dirs proj/src/lib proj/docs proj/.git/objects proj/.cache
  seed_log "${HOME}/proj"
  START_DIR="${HOME}/proj"
  run_cd .
  assert_status 0
  [[ $(candidates | sort) == "$(printf '%s\n' docs src src/lib)" ]] ||
    _fail "unexpected candidates" "$(candidates)"
}

@test "cd . goes to the sub dir picked in the filter" {
  make_dirs proj/src/lib proj/docs
  seed_log "${HOME}/proj"
  START_DIR="${HOME}/proj"
  export ENHANCD_TEST_PICK=match:lib
  run_cd .
  assert_pwd "${HOME}/proj/src/lib"
}

@test "cd . lists sub dirs with fd when it is installed" {
  make_dirs proj/x proj/y
  seed_log "${HOME}/proj"
  printf '#!/bin/sh\nprintf "%%s\\n" y/ x/\n' >"${TEST_PATH}/fd"
  chmod +x "${TEST_PATH}/fd"
  START_DIR="${HOME}/proj"
  export ENHANCD_TEST_PICK=2
  run_cd .
  assert_candidates y/ x/
  assert_pwd "${HOME}/proj/x"
}

@test "cd . lists sub dirs with fdfind when fd is not installed" {
  make_dirs proj/x proj/y
  seed_log "${HOME}/proj"
  printf '#!/bin/sh\nprintf "%%s\\n" y/ x/\n' >"${TEST_PATH}/fdfind"
  chmod +x "${TEST_PATH}/fdfind"
  START_DIR="${HOME}/proj"
  export ENHANCD_TEST_PICK=2
  run_cd .
  assert_candidates y/ x/
  assert_pwd "${HOME}/proj/x"
}

@test "cd . lists sub dirs with fdfind when fd is an alias of it" {
  make_dirs proj/x proj/y
  seed_log "${HOME}/proj"
  printf '#!/bin/sh\nprintf "%%s\\n" y/ x/\n' >"${TEST_PATH}/fdfind"
  chmod +x "${TEST_PATH}/fdfind"
  START_DIR="${HOME}/proj"
  CD_CMD="alias fd=fdfind; cd"
  export ENHANCD_TEST_PICK=2
  run_cd .
  assert_status 0
  assert_stderr_empty
  assert_candidates y/ x/
  assert_pwd "${HOME}/proj/x"
}

@test "cd . lists sub dirs with fd when fd is also an alias with options" {
  make_dirs proj/x proj/y
  seed_log "${HOME}/proj"
  printf '#!/bin/sh\nprintf "%%s\\n" y/ x/\n' >"${TEST_PATH}/fd"
  chmod +x "${TEST_PATH}/fd"
  START_DIR="${HOME}/proj"
  CD_CMD="alias fd='fd --color=never'; cd"
  export ENHANCD_TEST_PICK=2
  run_cd .
  assert_status 0
  assert_candidates y/ x/
  assert_pwd "${HOME}/proj/x"
}

@test "ENHANCD_ENABLE_SINGLE_DOT=false makes cd . stay" {
  make_dirs proj/src proj/docs
  seed_log "${HOME}/proj"
  export ENHANCD_ENABLE_SINGLE_DOT=false
  START_DIR="${HOME}/proj"
  run_cd .
  assert_pwd "${HOME}/proj"
  assert_filter_not_called
}

@test "ENHANCD_ARG_SINGLE_DOT moves the sub dir list to another argument" {
  make_dirs proj/src proj/docs
  seed_log "${HOME}/proj"
  export ENHANCD_ARG_SINGLE_DOT=,
  START_DIR="${HOME}/proj"
  export ENHANCD_TEST_PICK=match:src
  run_cd ,
  assert_pwd "${HOME}/proj/src"

  run_cd .
  assert_pwd "${HOME}/proj"
  assert_filter_not_called
}

@test "cd .. offers / in the root dir" {
  seed_log "${HOME}"
  START_DIR=/
  run_cd ..
  assert_status 0
  assert_pwd /
}
