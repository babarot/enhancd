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
