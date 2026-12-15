#!/usr/bin/env bats
# The functions of the awk core (enhancd.awk), called one by one from the
# awk files in test/awk, on the awk enhancd would use (TEST_AWK).

load test_helper

unit() {
  local awk
  awk="$(type -P "${TEST_AWK:-gawk}" || type -P awk)"
  # PATH for the commands the core runs (find, sh)
  run env -i HOME="${HOME}" PATH="${PATH}" T_TMP="${BATS_TEST_TMPDIR}" "${awk}" \
    -f "${TEST_ROOT}/awk/assert.awk" \
    -f "${TEST_ROOT}/awk/$1_test.awk" \
    -f "${REPO_ROOT}/functions/enhancd/lib/enhancd.awk" </dev/null
  [[ ${status} -eq 0 ]] || _fail "$1_test.awk failed" "${output}"
  # The helpers print only failures, so anything else came from the core
  [[ -z ${output} ]] || _fail "$1_test.awk printed something" "${output}"
}

@test "strings and settings" {
  unit strings
}

@test "globs of ENHANCD_IGNORE and ENHANCD_FORGET" {
  unit patterns
}

@test "fuzzy search of the history" {
  unit search
}

@test "options of cd and config.ltsv" {
  unit options
}

@test "reading the log and walking the dirs" {
  local w="${BATS_TEST_TMPDIR}/w"
  mkdir -p "${w}/p/a/deep" "${w}/p/b" "${w}/p/.hidden/x" "${w}/q'uote"
  unit log
}
