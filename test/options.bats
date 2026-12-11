#!/usr/bin/env bats
# --help, the cd flags passed through, and custom options from config.ltsv.

load test_helper

write_config() {
  mkdir -p "${HOME}/.config/enhancd"
  printf '%s\n' "$@" >"${HOME}/.config/enhancd/config.ltsv"
}

@test "cd --help prints the usage and the options" {
  known_bug fish "options are not listed (#233)"
  make_dirs a
  seed_log "${HOME}/a"
  run_cd --help
  assert_status 0
  [[ ${output} == *"Usage: cd [OPTIONS] [dir]"* ]] || _fail "no usage"
  [[ ${output} == *"-h, --help"* ]] || _fail "-h is not listed"
  assert_pwd "${HOME}"
}

@test "cd -h prints the usage" {
  known_bug fish "-h is not handled (#233)"
  make_dirs a
  seed_log "${HOME}/a"
  run_cd -h
  assert_status 0
  [[ ${output} == *"Usage: cd [OPTIONS] [dir]"* ]] || _fail "no usage"
}

@test "cd --help lists custom options from config.ltsv" {
  known_bug fish "options are not listed (#233)"
  make_dirs a
  seed_log "${HOME}/a"
  write_config $'short:-G\tlong:--ghq\tdesc:Show ghq path\tfunc:echo x\tcondition:'
  run_cd --help
  [[ ${output} == *"-G, --ghq"*"Show ghq path"* ]] || _fail "-G is not listed"
}

@test "a custom option offers the output of its func" {
  known_bug fish "config.ltsv files are not read"
  make_dirs a p1 p2
  seed_log "${HOME}/a"
  write_config $'short:-G\tlong:--ghq\tdesc:test\tfunc:echo '"${HOME}/p1; echo ${HOME}/p2"$'\tcondition:'
  export ENHANCD_TEST_PICK=2
  run_cd -G
  assert_status 0
  assert_candidates "${HOME}/p1" "${HOME}/p2"
  assert_pwd "${HOME}/p2"
}

@test "a custom option also works by its long name" {
  known_bug fish "config.ltsv files are not read"
  make_dirs a p1 p2
  seed_log "${HOME}/a"
  write_config $'short:-G\tlong:--ghq\tdesc:test\tfunc:echo '"${HOME}/p1; echo ${HOME}/p2"$'\tcondition:'
  run_cd --ghq
  assert_pwd "${HOME}/p1"
}

@test "the format label turns the picked line into a path" {
  known_bug fish "config.ltsv files are not read"
  make_dirs a base/p1 base/p2
  seed_log "${HOME}/a"
  write_config $'short:-G\tlong:\tdesc:test\tfunc:echo p1; echo p2\tcondition:\tformat:$HOME/base/%'
  export ENHANCD_TEST_PICK=2
  run_cd -G
  assert_status 0
  assert_candidates p1 p2
  assert_pwd "${HOME}/base/p2"
}

@test "a custom option whose condition fails is refused" {
  make_dirs a
  seed_log "${HOME}/a"
  write_config $'short:-G\tlong:\tdesc:test\tfunc:echo /\tcondition:false'
  START_DIR="${HOME}/a"
  run_cd -G
  assert_status 1
  [[ -n ${stderr} ]] || _fail "no error message"
  assert_pwd "${HOME}/a"
}

@test "an unknown option fails and stays" {
  make_dirs a
  seed_log "${HOME}/a"
  START_DIR="${HOME}/a"
  run_cd --no-such-option
  [[ ${status} -ne 0 ]]
  assert_pwd "${HOME}/a"
}

@test "cd -P resolves a symlink, as the builtin cd does" {
  only_on bash zsh
  make_dirs a real
  ln -s "${HOME}/real" "${HOME}/link"
  seed_log "${HOME}/a"
  run_cd -P link
  assert_status 0
  assert_pwd "${HOME}/real"
}

@test "cd -L keeps a symlink, as the builtin cd does" {
  only_on bash zsh
  make_dirs a real
  ln -s "${HOME}/real" "${HOME}/link"
  seed_log "${HOME}/a"
  run_cd -L link
  assert_status 0
  assert_pwd "${HOME}/link"
}
