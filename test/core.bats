#!/usr/bin/env bats
# The awk core (enhancd.awk) called directly, on the awk enhancd would use.

load test_helper

core() {
  local awk
  awk="$(type -P "${TEST_AWK:-gawk}" || type -P awk)"
  env -i HOME="${HOME}" "${CORE_ENV[@]}" "${awk}" \
    -f "${REPO_ROOT}/functions/enhancd/lib/enhancd.awk" -- "$@"
}

CORE_ENV=()

@test "narrow forgets nothing when no dir was found at all" {
  CORE_ENV=("ENHANCD_FORGET=/wt/*")
  printf '%s\n' /wt/b /wt/a >"${BATS_TEST_TMPDIR}/log"
  run core narrow history /nowhere "${BATS_TEST_TMPDIR}/log" </dev/null
  [[ ${status} -eq 0 ]]
  [[ -z ${output} ]] || _fail "unexpected output" "${output}"
}

@test "narrow forgets the checked dirs that were not found" {
  CORE_ENV=("ENHANCD_FORGET=/wt/*")
  printf '%s\n' /x/d /wt/c /x/b /wt/a >"${BATS_TEST_TMPDIR}/log"
  run core narrow history /nowhere "${BATS_TEST_TMPDIR}/log" <<<$'/x/d\n'
  [[ ${output} == $'/x/d\n\n/wt/a\n/wt/c' ]] || _fail "unexpected output" "${output}"
}

@test "narrow mru drops HOME and the current dir and keeps the order" {
  CORE_ENV=("ENHANCD_HYPHEN_NUM=2")
  printf '%s\n' /a /b "${HOME}" /c >"${BATS_TEST_TMPDIR}/log"
  run core narrow mru /c "${BATS_TEST_TMPDIR}/log" <<<"/c
${HOME}
/b
/a"
  [[ ${output} == $'/b\n/a' ]] || _fail "unexpected output" "${output}"
}

@test "update removes the dirs given on stdin" {
  printf '%s\n' /a /b /c >"${BATS_TEST_TMPDIR}/log"
  run core update "${BATS_TEST_TMPDIR}/log" "${BATS_TEST_TMPDIR}/tmp" /c <<<"/b"
  [[ ${status} -eq 0 ]]
  [[ $(cat "${BATS_TEST_TMPDIR}/tmp") == "$(printf '%s\n' /a "${HOME}" /c)" ]] ||
    _fail "unexpected log" "$(cat "${BATS_TEST_TMPDIR}/tmp")"
}

@test "an unknown mode fails" {
  run core nope
  [[ ${status} -ne 0 ]]
}

# macOS awk compares strings by collation; in a UTF-8 locale, many
# characters collate equal
utf8_locale() {
  if [[ $(uname) == Darwin ]]; then echo en_US.UTF-8; else echo C.UTF-8; fi
}

@test "narrow drops only the current dir, also among non-ASCII names" {
  CORE_ENV=("LC_ALL=$(utf8_locale)")
  printf '%s\n' /x/a /x/語 /x/日本 >"${BATS_TEST_TMPDIR}/log"
  run core narrow history /x/日本 "${BATS_TEST_TMPDIR}/log" <<<$'/x/日本\n/x/語\n/x/a\n'
  [[ ${output} == $'/x/語\n/x/a' ]] || _fail "unexpected output" "${output}"
}

@test "parents ends with / also for a non-ASCII top dir" {
  CORE_ENV=("LC_ALL=$(utf8_locale)")
  run core parents /日本/語
  [[ ${output} == $'/日本\n/' ]] || _fail "unexpected output" "${output}"
}

@test "update tells a visited non-ASCII dir from another one" {
  CORE_ENV=("LC_ALL=$(utf8_locale)")
  mkdir -p "${HOME}/語/child"
  printf '%s\n' "${HOME}/日本" >"${BATS_TEST_TMPDIR}/log"
  run core update "${BATS_TEST_TMPDIR}/log" "${BATS_TEST_TMPDIR}/tmp" "${HOME}/語" </dev/null
  grep -qxF "${HOME}/語/child" "${BATS_TEST_TMPDIR}/tmp" || _fail "the first visit was not seen" "$(cat "${BATS_TEST_TMPDIR}/tmp")"
}

# list

@test "list prints the log newest first, each once, without ignored dirs" {
  CORE_ENV=("ENHANCD_IGNORE=/tmp/*")
  printf '%s\n' /a /b /a "" /tmp/x >"${BATS_TEST_TMPDIR}/log"
  run core list "${BATS_TEST_TMPDIR}/log"
  [[ ${output} == $'/a\n/b' ]] || _fail "unexpected output" "${output}"
}

# narrow

@test "narrow home offers HOME first" {
  printf '%s\n' /a /b >"${BATS_TEST_TMPDIR}/log"
  run core narrow home /a "${BATS_TEST_TMPDIR}/log" <<<$'/b\n/a\n'
  [[ ${output} == "${HOME}"$'\n/b' ]] || _fail "unexpected output" "${output}"
}

@test "narrow home offers HOME once, also when it is in the log" {
  printf '%s\n' /a "${HOME}" /b >"${BATS_TEST_TMPDIR}/log"
  run core narrow home /x "${BATS_TEST_TMPDIR}/log" <<<"/a
${HOME}
/b"
  [[ ${output} == "${HOME}"$'\n/b\n/a' ]] || _fail "unexpected output" "${output}"
}

@test "narrow shows HOME as ~ with ENHANCD_USE_ABBREV" {
  CORE_ENV=("ENHANCD_USE_ABBREV=true")
  printf '%s\n' "${HOME}/src" /b >"${BATS_TEST_TMPDIR}/log"
  run core narrow home /b "${BATS_TEST_TMPDIR}/log" <<<"${HOME}/src"
  [[ ${output} == $'~\n~/src' ]] || _fail "unexpected output" "${output}"
}

@test "narrow history keeps the dirs matching the query" {
  printf '%s\n' /p/enhancd /q/src >"${BATS_TEST_TMPDIR}/log"
  run core narrow history /x "${BATS_TEST_TMPDIR}/log" enhnacd <<<$'/q/src\n/p/enhancd\n'
  [[ ${output} == /p/enhancd ]] || _fail "unexpected output" "${output}"
}

@test "narrow history does not let the current dir hide the others" {
  printf '%s\n' /p/docs /q/doc >"${BATS_TEST_TMPDIR}/log"
  run core narrow history /q/doc "${BATS_TEST_TMPDIR}/log" doc <<<$'/q/doc\n/p/docs\n'
  [[ ${output} == /p/docs ]] || _fail "unexpected output" "${output}"
}

@test "narrow mru stops at ENHANCD_HYPHEN_NUM" {
  CORE_ENV=("ENHANCD_HYPHEN_NUM=1")
  printf '%s\n' /a /b /c >"${BATS_TEST_TMPDIR}/log"
  run core narrow mru /x "${BATS_TEST_TMPDIR}/log" <<<$'/a\n/b\n/c\n'
  [[ ${output} == /c ]] || _fail "unexpected output" "${output}"
}

@test "narrow fails on an unknown kind" {
  : >"${BATS_TEST_TMPDIR}/log"
  run core narrow nope /x "${BATS_TEST_TMPDIR}/log" </dev/null
  [[ ${status} -eq 2 ]] || _fail "expected status 2, got ${status}"
  [[ ${output} == *"unknown kind: nope"* ]] || _fail "unexpected output" "${output}"
}

# update

@test "update fails with too few arguments" {
  run core update "${BATS_TEST_TMPDIR}/log" </dev/null
  [[ ${status} -eq 2 ]] || _fail "expected status 2, got ${status}"
}

@test "update writes nothing when no dir is left" {
  CORE_ENV=("HOME=" "ENHANCD_IGNORE=/ign/*")
  : >"${BATS_TEST_TMPDIR}/log"
  run core update "${BATS_TEST_TMPDIR}/log" "${BATS_TEST_TMPDIR}/tmp" /ign </dev/null
  [[ ${status} -eq 1 ]] || _fail "expected status 1, got ${status}"
  [[ ! -e ${BATS_TEST_TMPDIR}/tmp ]] || _fail "tmp was written"
}

@test "update cuts the log to ENHANCD_LOG_LIMIT and keeps the original once" {
  CORE_ENV=("ENHANCD_LOG_LIMIT=2")
  local log="${BATS_TEST_TMPDIR}/log" tmp="${BATS_TEST_TMPDIR}/tmp"
  printf '%s\n' /a /b /c >"${log}"
  run core update "${log}" "${tmp}" /c </dev/null
  [[ $(cat "${tmp}") == "${HOME}"$'\n/c' ]] || _fail "unexpected log" "$(cat "${tmp}")"
  [[ $(cat "${log}.bak") == $'/a\n/b\n/c' ]] || _fail "unexpected backup" "$(cat "${log}.bak")"

  # A backup that is there already is left as it is
  printf '%s\n' /d /e /f >"${log}"
  run core update "${log}" "${tmp}" /f </dev/null
  [[ $(cat "${log}.bak") == $'/a\n/b\n/c' ]] || _fail "the backup changed" "$(cat "${log}.bak")"
}

@test "update falls back to 1000 for a bad ENHANCD_LOG_LIMIT" {
  CORE_ENV=("ENHANCD_LOG_LIMIT=0")
  local log="${BATS_TEST_TMPDIR}/log" tmp="${BATS_TEST_TMPDIR}/tmp"
  printf '%s\n' /a /b /c >"${log}"
  run core update "${log}" "${tmp}" /c </dev/null
  [[ $(cat "${tmp}") == $'/a\n/b\n'"${HOME}"$'\n/c' ]] || _fail "unexpected log" "$(cat "${tmp}")"
  [[ ! -e ${log}.bak ]] || _fail "a backup was made"
}

# args <shell> <pwd> <oldpwd> <config> <config> <config> [<arg> <dir>]...
#
# The output is compared as a whole, with its last empty lines: the shell
# reads it line by line (action, flags, then what the action needs).

# args_is <want> <shell> [<arg> <dir>]...: pwd is /a/b, oldpwd is OLD (/old
# when unset), and the config is config.ltsv in the test dir.
args_is() {
  local want="$1" shell="$2"
  shift 2
  # The status after the output keeps its last newlines from being dropped
  output="$(core args "${shell}" /a/b "${OLD-/old}" "${BATS_TEST_TMPDIR}/config.ltsv" \
    /none/1 /none/2 "$@" </dev/null; echo ".$?")"
  status="${output##*.}"
  output="${output%.*}"
  [[ ${status} -eq 0 ]] || _fail "expected status 0, got ${status}"
  [[ ${output} == "${want}" ]] || _fail "unexpected output" "$(printf '%q' "${output}")"
}

config() {
  printf '%s\n' "$@" >"${BATS_TEST_TMPDIR}/config.ltsv"
}

@test "args with no argument offers HOME and the history" {
  args_is $'pick\n\nhome\n\n' bash
}

@test "args with no argument goes HOME when ENHANCD_ENABLE_HOME is false" {
  CORE_ENV=("ENHANCD_ENABLE_HOME=false")
  args_is "cd"$'\n\n'"${HOME}"$'\n' bash
}

@test "args with no argument goes HOME when ENHANCD_ARG_HOME is set" {
  CORE_ENV=("ENHANCD_ARG_HOME=,")
  args_is "cd"$'\n\n'"${HOME}"$'\n' bash
  args_is $'pick\n\nhome\n\n' bash , ""
}

@test "args with one dir goes there, and with a name that is not one searches" {
  args_is $'cd\n\n/abs/src\n' bash src /abs/src
  args_is $'pick\n\nhistory\nsrc\n' bash src ""
}

@test "args with more than one argument passes them to the builtin cd" {
  args_is $'cd\n\na\nb\n' zsh a "" b ""
}

@test "args with - goes back, and fails without OLDPWD" {
  args_is $'cd\n\n/old\n' bash - ""
  OLD="" args_is $'error\n\ncd: OLDPWD not set\n' bash - ""
}

@test "args with ENHANCD_ARG_HYPHEN offers the recent dirs" {
  CORE_ENV=("ENHANCD_ARG_HYPHEN=-")
  args_is $'pick\n\nmru\n\n' bash - ""
  CORE_ENV=("ENHANCD_ARG_HYPHEN=-" "ENHANCD_ENABLE_HYPHEN=false")
  args_is $'cd\n\n/old\n' bash - ""
}

@test "args with ENHANCD_ARG_DOUBLE_DOT offers the parent dirs" {
  args_is $'cd\n\n..\n' bash .. ""
  CORE_ENV=("ENHANCD_ARG_DOUBLE_DOT=..")
  args_is $'pick-raw\n\n/a\n/\n' bash .. ""
  CORE_ENV=("ENHANCD_ARG_DOUBLE_DOT=.." "ENHANCD_ENABLE_DOUBLE_DOT=false")
  args_is $'cd\n\n..\n' bash .. ""
}

@test "args with ENHANCD_ARG_SINGLE_DOT offers the dirs under the current one" {
  args_is $'cd\n\n.\n' bash . ""
  CORE_ENV=("ENHANCD_ARG_SINGLE_DOT=.")
  args_is $'current\n\n' bash . ""
  CORE_ENV=("ENHANCD_ARG_SINGLE_DOT=." "ENHANCD_ENABLE_SINGLE_DOT=false")
  args_is $'cd\n\n.\n' bash . ""
}

@test "args passes the flags of the builtin cd on" {
  args_is $'cd\n-L -P\n/abs/src\n' bash -L "" -P "" src /abs/src
  args_is $'pick\n-q\nhistory\nsrc\n' zsh -q "" src ""
}

@test "args takes what follows -- as dirs" {
  args_is $'pick\n--\nhistory\n-x\n' bash -- "" -x ""
  args_is $'cd\n--\n-x\n-y\n' bash -- "" -x "" -y ""
}

@test "args runs an option of config.ltsv" {
  CORE_ENV=("SHELL=/bin/sh")
  config $'short:-G\tlong:--ghq\tfunc:ghq list\tformat:%/x'
  args_is $'run\n\nghq list\n%/x\n' bash -G ""
  args_is $'run\n-P\nghq list\n%/x\n' bash -P "" --ghq ""
}

@test "args tells an unknown option" {
  config ""
  args_is $'error\n\n-z: no such option\n' bash -z ""
  args_is $'error\n\n-q: no such option\n' bash -q ""
}

@test "args -h prints the options that can be used now" {
  CORE_ENV=("SHELL=/bin/sh" "_ENHANCD_VERSION=9.9.9")
  config \
    $'short:-G\tlong:--ghq\tdesc:From ghq\tfunc:ghq list\tcondition:true' \
    $'short:-n\tlong:--never\tdesc:Never\tfunc:x\tcondition:false' \
    $'long:--only-long\tdesc:Long only\tfunc:x' \
    $'short:-h\tlong:--help\tdesc:Show help\tfunc:x' \
    $'short:-s\tdesc:Short only\tfunc:x'
  args_is "print

Usage: cd [OPTIONS] [dir]

OPTIONS:
  -h, --help          Show help
  -L                  (default) retain symbolic links ignoring CHASE_LINKS
  -P                  (default) resolve symbolic links as CHASE_LINKS
  -G, --ghq           From ghq
      --only-long     Long only
  -s                  Short only

Version: 9.9.9
" bash --help ""
}

@test "args -h says when no option can be used" {
  CORE_ENV=("_ENHANCD_VERSION=9.9.9")
  config ""
  args_is "print

Usage: cd [OPTIONS] [dir]

OPTIONS:
  No available options now

Version: 9.9.9
" fish -h ""
}
