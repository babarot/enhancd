#!/usr/bin/env bats
# How the candidates from the log are narrowed: existence, search, limits,
# ENHANCD_IGNORE and ENHANCD_FORGET.

load test_helper

@test "a missing dir with a similar name does not hide a dir that matches the name" {
  make_dirs a/xfoobar
  seed_log "${HOME}/a/xfoobar" "${HOME}/gone/fo"
  run_cd foo
  assert_status 0
  assert_pwd "${HOME}/a/xfoobar"
}

@test "cd - skips missing dirs and still offers ENHANCD_HYPHEN_NUM dirs" {
  make_dirs d1 d2 d3 d4
  seed_log "${HOME}/d1" "${HOME}/d2" "${HOME}/gone1" "${HOME}/d3" "${HOME}/gone2" "${HOME}/d4"
  export ENHANCD_HYPHEN_NUM=3
  run_cd -
  assert_candidates "${HOME}/d4" "${HOME}/d3" "${HOME}/d2"
}

@test "a visited symlink to a dir is offered by its own path" {
  make_dirs real a
  ln -s "${HOME}/real" "${HOME}/link"
  seed_log "${HOME}/link" "${HOME}/a"
  START_DIR="${HOME}/a"
  run_cd
  assert_candidates "${HOME}" "${HOME}/link"
}

@test "dirs with spaces and backslashes are offered as they are" {
  make_dirs 'with space' 'back\slash' a
  seed_log "${HOME}/with space" "${HOME}/back\\slash" "${HOME}/a"
  START_DIR="${HOME}/a"
  run_cd
  assert_candidates "${HOME}" "${HOME}/back\\slash" "${HOME}/with space"
}

@test "a name with regex characters does not break the search" {
  make_dirs 'x/c++' a
  seed_log "${HOME}/x/c++" "${HOME}/a"
  START_DIR="${HOME}/a"
  run_cd 'c++'
  assert_pwd "${HOME}/x/c++"
}

@test "a name that is not a valid regex still finds the dir" {
  make_dirs 'x/foo(bar)' a
  seed_log "${HOME}/x/foo(bar)" "${HOME}/a"
  START_DIR="${HOME}/a"
  run_cd 'foo('
  assert_status 0
  assert_stderr_empty
  assert_pwd "${HOME}/x/foo(bar)"
}

@test "a dir is found through CDPATH before the log" {
  make_dirs base/target logged/target a
  seed_log "${HOME}/logged/target" "${HOME}/a"
  START_DIR="${HOME}/a"
  TEST_CDPATH="${HOME}/base"
  run_cd target
  assert_pwd "${HOME}/base/target"
}

@test "dirs in the log matching ENHANCD_IGNORE are not offered" {
  make_dirs a b tmp/w
  seed_log "${HOME}/tmp/w" "${HOME}/b" "${HOME}/a"
  export ENHANCD_IGNORE="${HOME}/tmp/*"
  START_DIR="${HOME}/a"
  export ENHANCD_TEST_PICK=2
  run_cd
  assert_candidates "${HOME}" "${HOME}/b"
  # They stay in the log, until it grows past ENHANCD_LOG_LIMIT
  assert_log_contains "${HOME}/tmp/w"
}

@test "missing dirs are hidden but kept in the log by default" {
  make_dirs a b
  seed_log "${HOME}/gone" "${HOME}/b" "${HOME}/a"
  START_DIR="${HOME}/a"
  export ENHANCD_TEST_PICK=2
  run_cd
  assert_pwd "${HOME}/b"
  assert_log_contains "${HOME}/gone"
}

@test "missing dirs matching ENHANCD_FORGET are removed from the log after cd" {
  make_dirs a b wt/live
  seed_log "${HOME}/wt/gone" "${HOME}/other/gone" "${HOME}/wt/live" "${HOME}/b" "${HOME}/a"
  export ENHANCD_FORGET="${HOME}/wt/*"
  START_DIR="${HOME}/a"
  export ENHANCD_TEST_PICK=2
  run_cd
  assert_pwd "${HOME}/b"
  ! log_lines | grep -qxF "${HOME}/wt/gone" || _fail "a forgettable missing dir was kept" "$(log_lines)"
  assert_log_contains "${HOME}/other/gone" "${HOME}/wt/live"
}

@test "nothing is forgotten when the filter is cancelled" {
  make_dirs a b
  seed_log "${HOME}/wt/gone" "${HOME}/b" "${HOME}/a"
  export ENHANCD_FORGET="${HOME}/wt/*"
  START_DIR="${HOME}/a"
  export ENHANCD_TEST_PICK=none
  run_cd
  assert_log_contains "${HOME}/wt/gone"
}

@test "cd - and cd <name> forget missing dirs too" {
  make_dirs a b x/proj
  seed_log "${HOME}/wt/gone" "${HOME}/x/proj" "${HOME}/b" "${HOME}/a"
  export ENHANCD_FORGET="${HOME}/wt/*"
  START_DIR="${HOME}/a"
  run_cd proj
  assert_pwd "${HOME}/x/proj"
  ! log_lines | grep -qxF "${HOME}/wt/gone" || _fail "kept after cd <name>" "$(log_lines)"

  seed_log "${HOME}/wt/gone" "${HOME}/b" "${HOME}/a"
  run_cd -
  ! log_lines | grep -qxF "${HOME}/wt/gone" || _fail "kept after cd -" "$(log_lines)"
}

@test "ENHANCD_USE_ABBREV goes to the dir also when there is one candidate" {
  make_dirs a x/proj
  seed_log "${HOME}/x/proj" "${HOME}/a"
  export ENHANCD_USE_ABBREV=true
  START_DIR="${HOME}/a"
  run_cd proj
  assert_status 0
  assert_pwd "${HOME}/x/proj"
}

@test "ENHANCD_USE_ABBREV leaves cd .. with full paths" {
  make_dirs top/here
  START_DIR="${HOME}/top/here"
  seed_log "${HOME}/top/here"
  export ENHANCD_USE_ABBREV=true
  run_cd ..
  [[ $(candidates | head -n 2) == "$(printf '%s\n' "${HOME}/top" "${HOME}")" ]] ||
    _fail "parents are not full paths" "$(candidates)"
}

@test "a missing dir in the log does not break cd under pipefail" {
  only_on bash zsh
  make_dirs a b
  seed_log "${HOME}/gone" "${HOME}/b" "${HOME}/a"
  START_DIR="${HOME}/a"
  export ENHANCD_TEST_PICK=2
  CD_CMD='set -o pipefail; cd'
  run_cd
  assert_status 0
  assert_pwd "${HOME}/b"
}
