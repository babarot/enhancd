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
  run core narrow history /nowhere <<<$'/wt/a\n/wt/b\n'
  [[ ${status} -eq 0 ]]
  [[ -z ${output} ]] || _fail "unexpected output" "${output}"
}

@test "narrow forgets the checked dirs that were not found" {
  CORE_ENV=("ENHANCD_FORGET=/wt/*")
  run core narrow history /nowhere <<<$'/wt/a\n/x/b\n/wt/c\n/x/d\n\n/x/d\n'
  [[ ${output} == $'/x/d\n\n/wt/a\n/wt/c' ]] || _fail "unexpected output" "${output}"
}

@test "narrow mru drops HOME and the current dir and keeps the order" {
  CORE_ENV=("ENHANCD_HYPHEN_NUM=2")
  run core narrow mru /c <<<"/c
${HOME}
/b
/a

/c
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
