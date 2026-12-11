#!/usr/bin/env bats
# cd with no argument and with a directory name.

load test_helper

@test "cd with no argument offers HOME, then visited dirs newest first" {
  make_dirs a b c
  seed_log "${HOME}/a" "${HOME}/b" "${HOME}/c"
  run_cd
  assert_status 0
  assert_candidates "${HOME}" "${HOME}/c" "${HOME}/b" "${HOME}/a"
  assert_pwd "${HOME}"
}

@test "cd with no argument goes to the dir picked in the filter" {
  make_dirs a b c
  seed_log "${HOME}/a" "${HOME}/b" "${HOME}/c"
  export ENHANCD_TEST_PICK=3
  run_cd
  assert_status 0
  assert_pwd "${HOME}/b"
}

@test "visited dirs that no longer exist are not offered" {
  make_dirs a c
  seed_log "${HOME}/a" "${HOME}/gone" "${HOME}/c"
  run_cd
  assert_candidates "${HOME}" "${HOME}/c" "${HOME}/a"
}

@test "the current dir is not offered" {
  make_dirs a b c
  seed_log "${HOME}/a" "${HOME}/b" "${HOME}/c"
  START_DIR="${HOME}/b"
  run_cd
  assert_candidates "${HOME}" "${HOME}/c" "${HOME}/a"
}

@test "a dir visited more than once is offered once, by its latest visit" {
  make_dirs a b
  seed_log "${HOME}/a" "${HOME}/b" "${HOME}/a"
  run_cd
  assert_candidates "${HOME}" "${HOME}/a" "${HOME}/b"
}

@test "the filter is offered no empty line" {
  known_bug fish "an empty line is passed to the filter"
  make_dirs a b
  seed_log "${HOME}/a" "${HOME}/b"
  run_cd
  ! grep -qx '' "${STATE}/candidates" || _fail "an empty line was offered" "$(cat "${STATE}/candidates")"
}

@test "cancelling the filter stays in the current dir" {
  make_dirs a b c
  seed_log "${HOME}/a" "${HOME}/b" "${HOME}/c"
  START_DIR="${HOME}/a"
  export ENHANCD_TEST_PICK=none
  run_cd
  assert_pwd "${HOME}/a"
}

@test "cd <dir> that exists goes there without the filter" {
  known_bug fish "a single candidate reaches cd with an extra empty argument (#221)"
  make_dirs a proj
  seed_log "${HOME}/a"
  run_cd proj
  assert_status 0
  assert_pwd "${HOME}/proj"
  assert_filter_not_called
}

@test "cd <absolute path> goes there" {
  known_bug fish "a single candidate reaches cd with an extra empty argument (#221)"
  make_dirs a b/c
  seed_log "${HOME}/a"
  START_DIR="${HOME}/a"
  run_cd "${HOME}/b/c"
  assert_status 0
  assert_pwd "${HOME}/b/c"
}

@test "cd <name> not in the current dir goes to the visited dir of that name" {
  known_bug fish "a single candidate reaches cd with an extra empty argument (#221)"
  make_dirs src/enhancd other
  seed_log "${HOME}/src/enhancd" "${HOME}/other"
  run_cd enhancd
  assert_status 0
  assert_pwd "${HOME}/src/enhancd"
  assert_filter_not_called
}

@test "cd <name> offers every visited dir of that name, newest first" {
  make_dirs src/enhancd work/enhancd other
  seed_log "${HOME}/src/enhancd" "${HOME}/other" "${HOME}/work/enhancd"
  export ENHANCD_TEST_PICK=2
  run_cd enhancd
  assert_candidates "${HOME}/work/enhancd" "${HOME}/src/enhancd"
  assert_pwd "${HOME}/src/enhancd"
}

@test "cd <name> with a typo finds the dir with a similar name" {
  known_bug fish "a single candidate reaches cd with an extra empty argument (#221)"
  make_dirs src/enhancd other
  seed_log "${HOME}/src/enhancd" "${HOME}/other"
  run_cd enhacnd
  assert_status 0
  assert_pwd "${HOME}/src/enhancd"
}

@test "cd <name> that matches nothing fails and stays" {
  known_bug fish "returns 0 when nothing matches"
  make_dirs a b
  seed_log "${HOME}/a" "${HOME}/b"
  START_DIR="${HOME}/a"
  run_cd zzzzzz
  [[ ${status} -ne 0 ]]
  assert_pwd "${HOME}/a"
}
