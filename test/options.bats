#!/usr/bin/env bats
# --help, the cd flags passed through, and custom options from config.ltsv.

load test_helper

write_config() {
  mkdir -p "${HOME}/.config/enhancd"
  printf '%s\n' "$@" >"${HOME}/.config/enhancd/config.ltsv"
}

@test "cd --help prints the usage and the options" {
  make_dirs a
  seed_log "${HOME}/a"
  run_cd --help
  assert_status 0
  [[ ${output} == *"Usage: cd [OPTIONS] [dir]"* ]] || _fail "no usage"
  [[ ${output} == *"-h, --help"* ]] || _fail "-h is not listed"
  assert_pwd "${HOME}"
}

@test "cd -h prints the usage" {
  make_dirs a
  seed_log "${HOME}/a"
  run_cd -h
  assert_status 0
  [[ ${output} == *"Usage: cd [OPTIONS] [dir]"* ]] || _fail "no usage"
}

@test "cd --help lists custom options from config.ltsv" {
  make_dirs a
  seed_log "${HOME}/a"
  write_config $'short:-G\tlong:--ghq\tdesc:Show ghq path\tfunc:echo x\tcondition:'
  run_cd --help
  [[ ${output} == *"-G, --ghq"*"Show ghq path"* ]] || _fail "-G is not listed"
}

@test "a custom option offers the output of its func" {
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
  make_dirs a p1 p2
  seed_log "${HOME}/a"
  write_config $'short:-G\tlong:--ghq\tdesc:test\tfunc:echo '"${HOME}/p1; echo ${HOME}/p2"$'\tcondition:'
  run_cd --ghq
  assert_pwd "${HOME}/p1"
}

@test "the format label turns the picked line into a path" {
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

@test "cd --help lists the options of the builtin cd of the shell" {
  make_dirs a
  seed_log "${HOME}/a"
  run_cd --help
  if is_shell zsh; then
    [[ ${output} == *"-q "* && ${output} == *"-P "* ]] || _fail "-q or -P is not listed"
  elif is_shell bash; then
    [[ ${output} != *"-q "* && ${output} == *"-P "* ]] || _fail "wrong builtin options"
  else
    [[ ${output} != *"-q "* && ${output} != *"-P "* ]] || _fail "fish cd has no such options"
  fi
}

@test "cd --help lists only the options whose condition holds" {
  make_dirs a
  seed_log "${HOME}/a"
  write_config \
    $'short:-Y\tlong:\tdesc:shown\tfunc:echo /\tcondition:true' \
    $'short:-N\tlong:\tdesc:hidden\tfunc:echo /\tcondition:false'
  run_cd --help
  [[ ${output} == *"-Y"*"shown"* ]] || _fail "-Y is not listed"
  [[ ${output} != *"hidden"* ]] || _fail "-N is listed"
}

@test "an option in ~/.config/enhancd overrides the one in ENHANCD_DIR" {
  make_dirs a p1 p2
  seed_log "${HOME}/a"
  mkdir -p "${ENHANCD_DIR}"
  printf '%s\n' $'short:-G\tlong:\tdesc:old\tfunc:echo '"${HOME}/p1"$'\tcondition:' >"${ENHANCD_DIR}/config.ltsv"
  write_config $'short:-G\tlong:\tdesc:new\tfunc:echo '"${HOME}/p2"$'\tcondition:'
  run_cd -G
  assert_pwd "${HOME}/p2"
}

@test "the format puts the picked line in every %, as text" {
  make_dirs a 'base/p 1/p 1'
  seed_log "${HOME}/a"
  write_config $'short:-G\tlong:\tdesc:test\tfunc:echo "p 1"\tcondition:\tformat:$HOME/base/%/%'
  run_cd -G
  assert_status 0
  assert_pwd "${HOME}/base/p 1/p 1"
}

@test "the picked line is not run as code" {
  make_dirs a base
  seed_log "${HOME}/a"
  write_config $'short:-G\tlong:\tdesc:test\tfunc:echo \'$(touch $HOME/ran)\'\tcondition:\tformat:$HOME/base/%'
  run_cd -G
  [[ ! -e ${HOME}/ran ]] || _fail "the picked line was run"
}

@test "two flags of the builtin cd print nothing" {
  only_on bash zsh
  make_dirs a
  seed_log "${HOME}/a"
  run_cd -L -P a
  assert_status 0
  [[ -z ${output} ]] || _fail "printed: ${output}"
  assert_pwd "${HOME}/a"
}

@test "a format starting with ~ is expanded" {
  make_dirs a src/p1
  seed_log "${HOME}/a"
  write_config $'short:-T\tlong:\tdesc:test\tfunc:echo p1\tcondition:\tformat:~/src/%'
  run_cd -T
  assert_status 0
  assert_pwd "${HOME}/src/p1"
}
