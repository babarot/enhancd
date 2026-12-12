#!/usr/bin/env bats
# cd - (ENHANCD_ARG_HYPHEN): recently visited dirs.

load test_helper

@test "cd - offers recent dirs newest first, without HOME and the current dir" {
  make_dirs a b c
  seed_log "${HOME}/a" "${HOME}" "${HOME}/b" "${HOME}/c"
  START_DIR="${HOME}/c"
  export ENHANCD_TEST_PICK=2
  run_cd -
  assert_status 0
  assert_candidates "${HOME}/b" "${HOME}/a"
  assert_pwd "${HOME}/a"
}

@test "cd - offers at most 10 dirs by default" {
  local i
  local -a dirs=()
  for i in $(seq 1 12); do
    make_dirs "d${i}"
    dirs+=("${HOME}/d${i}")
  done
  seed_log "${dirs[@]}"
  run_cd -
  [[ $(candidates | wc -l) -eq 10 ]] || _fail "expected 10 candidates" "$(candidates)"
  [[ $(candidates | head -n 1) == "${HOME}/d12" ]]
}

@test "ENHANCD_HYPHEN_NUM sets how many dirs cd - offers" {
  make_dirs d1 d2 d3 d4 d5
  seed_log "${HOME}/d1" "${HOME}/d2" "${HOME}/d3" "${HOME}/d4" "${HOME}/d5"
  export ENHANCD_HYPHEN_NUM=3
  run_cd -
  assert_candidates "${HOME}/d5" "${HOME}/d4" "${HOME}/d3"
}

@test "ENHANCD_ENABLE_HYPHEN=false makes cd - go to the previous dir" {
  make_dirs a b c
  seed_log "${HOME}/a" "${HOME}/b" "${HOME}/c"
  export ENHANCD_ENABLE_HYPHEN=false
  OLD_DIR="${HOME}/a"
  START_DIR="${HOME}/b"
  run_cd -
  assert_status 0
  assert_pwd "${HOME}/a"
  assert_filter_not_called
}

@test "ENHANCD_ARG_HYPHEN moves the recent list to another argument" {
  make_dirs a b c
  seed_log "${HOME}/a" "${HOME}/b" "${HOME}/c"
  export ENHANCD_ARG_HYPHEN=-l
  run_cd -l
  assert_candidates "${HOME}/c" "${HOME}/b" "${HOME}/a"
}

@test "with ENHANCD_ARG_HYPHEN set, cd - goes to the previous dir" {
  make_dirs a b c
  seed_log "${HOME}/a" "${HOME}/b" "${HOME}/c"
  export ENHANCD_ARG_HYPHEN=-l
  OLD_DIR="${HOME}/a"
  START_DIR="${HOME}/b"
  run_cd -
  assert_pwd "${HOME}/a"
  assert_filter_not_called
}

@test "cd - goes back to the dir before the last cd of enhancd" {
  make_dirs a b c
  seed_log "${HOME}/a" "${HOME}/b" "${HOME}/c"
  export ENHANCD_ENABLE_HYPHEN=false
  OLD_DIR="${HOME}/c"
  START_DIR="${HOME}/b"
  CD_CMD="cd ${HOME}/a; cd"
  run_cd -
  assert_status 0
  assert_pwd "${HOME}/b"
}

@test "cd - fails when there is no previous dir" {
  make_dirs a b
  seed_log "${HOME}/a" "${HOME}/b"
  export ENHANCD_ENABLE_HYPHEN=false
  START_DIR="${HOME}/a"
  if is_shell fish; then
    CD_CMD="set -e dirprev; cd"
  else
    CD_CMD="unset OLDPWD; cd"
  fi
  run_cd -
  assert_status 1
  assert_pwd "${HOME}/a"
}
