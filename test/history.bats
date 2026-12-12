#!/usr/bin/env bats
# What cd writes to the log.

load test_helper

@test "cd records the new dir as the newest entry" {
  make_dirs a b
  seed_log "${HOME}/a"
  run_cd b
  assert_log_last "${HOME}/b"
}

@test "the log always keeps HOME" {
  make_dirs a b
  seed_log "${HOME}/a"
  run_cd b
  assert_log_contains "${HOME}"
}

@test "a dir visited with cd is offered by the next cd, right after HOME" {
  make_dirs a b
  seed_log "${HOME}/a"
  run_cd b
  START_DIR="${HOME}/a"
  run_cd
  [[ $(candidates | head -n 2) == "$(printf '%s\n' "${HOME}" "${HOME}/b")" ]] ||
    _fail "b is not offered right after HOME" "$(candidates)"
}

@test "the first visit to a dir prints no error" {
  known_bug zsh "compdef is called before compinit (#205)"
  make_dirs top/here x
  seed_log "${HOME}/x"
  run_cd top/here
  assert_status 0
  assert_stderr_empty
}

@test "the first visit to a dir also records its sub dirs and its siblings" {
  make_dirs top/here/child top/sibling top/.hidden x
  seed_log "${HOME}/x"
  run_cd top/here
  assert_log_contains "${HOME}/top/here/child" "${HOME}/top/sibling"
  ! log_lines | grep -qF "${HOME}/top/.hidden" || _fail "hidden dir recorded" "$(log_lines)"
}

@test "a later visit does not record the neighbours again" {
  make_dirs top/here x
  seed_log "${HOME}/x" "${HOME}/top/here"
  make_dirs top/new
  run_cd top/here
  assert_pwd "${HOME}/top/here"
  ! log_lines | grep -qxF "${HOME}/top/new" || _fail "top/new recorded" "$(log_lines)"
}

@test "ENHANCD_HOOK_AFTER_CD runs in the new dir after cd" {
  make_dirs a b
  seed_log "${HOME}/a"
  export ENHANCD_HOOK_AFTER_CD='pwd >"$ENHANCD_TEST_STATE/hook"'
  run_cd b
  [[ $(cat "${STATE}/hook" 2>/dev/null) == "${HOME}/b" ]] || _fail "hook did not run in b"
}

@test "the log holds each dir once" {
  make_dirs a b c
  seed_log "${HOME}/a" "${HOME}/b" "${HOME}/a" "${HOME}/c" "${HOME}"
  run_cd b
  [[ -z $(log_lines | sort | uniq -d) ]] || _fail "duplicates in the log" "$(log_lines)"
  assert_log_last "${HOME}/b"
}

@test "the first visit does not record the siblings of the parent dirs" {
  make_dirs top/here top/sibling other x
  seed_log "${HOME}/x"
  run_cd top/here
  assert_log_contains "${HOME}/top/sibling"
  ! log_lines | grep -qxF "${HOME}/other" || _fail "a sibling of the parent was recorded" "$(log_lines)"
}

@test "ENHANCD_LOG_LIMIT caps the log, dropping the oldest entries" {
  make_dirs d1 d2 d3 d4 d5 d6
  seed_log "${HOME}/d1" "${HOME}/d2" "${HOME}/d3" "${HOME}/d4" "${HOME}/d5" "${HOME}/d6"
  export ENHANCD_LOG_LIMIT=4
  run_cd d6
  [[ $(log_lines) == "$(printf '%s\n' "${HOME}/d4" "${HOME}/d5" "${HOME}" "${HOME}/d6")" ]] ||
    _fail "unexpected log" "$(log_lines)"
}

@test "the log is capped at 1000 entries by default" {
  local i
  mkdir -p "${ENHANCD_DIR}"
  for ((i = 1; i <= 1200; i++)); do echo "${HOME}/gone${i}"; done >"${ENHANCD_DIR}/enhancd.log"
  make_dirs a
  echo "${HOME}/a" >>"${ENHANCD_DIR}/enhancd.log"
  run_cd a
  [[ $(log_lines | wc -l) -eq 1000 ]] || _fail "expected 1000 lines, got $(log_lines | wc -l)"
  assert_log_last "${HOME}/a"
}

@test "dirs found on a first visit do not push visited dirs out of a full log" {
  make_dirs a b big/here big/s1 big/s2 big/s3 big/s4 big/s5
  seed_log "${HOME}/a" "${HOME}/b"
  export ENHANCD_LOG_LIMIT=4
  run_cd big/here
  [[ $(log_lines) == "$(printf '%s\n' "${HOME}/a" "${HOME}/b" "${HOME}" "${HOME}/big/here")" ]] ||
    _fail "unexpected log" "$(log_lines)"
}

@test "the first cut of an oversized log keeps a backup of it" {
  make_dirs a
  seed_log "${HOME}/x1" "${HOME}/x2" "${HOME}/x3" "${HOME}/x4" "${HOME}/a"
  local original
  original="$(log_lines)"
  export ENHANCD_LOG_LIMIT=3
  run_cd a
  [[ $(cat "${ENHANCD_DIR}/enhancd.log.bak" 2>/dev/null) == "${original}" ]] ||
    _fail "no backup of the original log"

  seed_log "${HOME}/y1" "${HOME}/y2" "${HOME}/y3" "${HOME}/y4" "${HOME}/a"
  run_cd a
  [[ $(cat "${ENHANCD_DIR}/enhancd.log.bak") == "${original}" ]] || _fail "the backup was overwritten"
}

@test "dirs matching ENHANCD_IGNORE are not recorded" {
  make_dirs a tmp/w1/child proj/here proj/wt1
  seed_log "${HOME}/a"
  export ENHANCD_IGNORE="${HOME}/tmp/*:${HOME}/proj/wt1"
  run_cd tmp/w1
  assert_pwd "${HOME}/tmp/w1"
  ! log_lines | grep -qF "${HOME}/tmp" || _fail "an ignored dir was recorded" "$(log_lines)"

  START_DIR="${HOME}/a"
  run_cd "${HOME}/tmp"
  ! log_lines | grep -qxF "${HOME}/tmp" || _fail "X/* does not cover X itself" "$(log_lines)"

  run_cd "${HOME}/proj/here"
  assert_log_contains "${HOME}/proj/here"
  ! log_lines | grep -qxF "${HOME}/proj/wt1" || _fail "an ignored sibling was recorded" "$(log_lines)"
}

@test "updating the log leaves no temporary file behind" {
  make_dirs a b
  seed_log "${HOME}/a"
  run_cd b
  [[ $(ls -A "${ENHANCD_DIR}") == enhancd.log ]] || _fail "unexpected files" "$(ls -A "${ENHANCD_DIR}")"
}

@test "paths with spaces and backslashes are recorded as they are" {
  make_dirs a 'with space/back\slash'
  seed_log "${HOME}/a"
  run_cd "${HOME}/with space/back\\slash"
  assert_pwd "${HOME}/with space/back\\slash"
  assert_log_last "${HOME}/with space/back\\slash"
}

@test "ENHANCD_IGNORE takes non-ASCII and punctuation in patterns" {
  make_dirs a '日本/x' 'a.b+c/x' axbbc
  seed_log "${HOME}/a"
  # A UTF-8 locale makes BSD awk read the pattern as multibyte characters
  if [[ $(uname) == Darwin ]]; then TEST_LANG=en_US.UTF-8; else TEST_LANG=C.UTF-8; fi
  export ENHANCD_IGNORE="${HOME}/日本/*:${HOME}/a.b+c/*"
  run_cd "${HOME}/日本/x"
  assert_pwd "${HOME}/日本/x"
  [[ ${stderr} != *awk* ]] || _fail "awk failed" "${stderr}"
  ! log_lines | grep -qF "${HOME}/日本" || _fail "an ignored dir was recorded" "$(log_lines)"
  run_cd "${HOME}/axbbc"
  assert_log_last "${HOME}/axbbc"
  run_cd "${HOME}/a.b+c/x"
  ! log_lines | grep -qF "${HOME}/a.b+c" || _fail "an ignored dir was recorded" "$(log_lines)"
}

@test "the first visit to an ignored dir does not record its siblings" {
  make_dirs top/here top/sibling x
  seed_log "${HOME}/x"
  export ENHANCD_IGNORE="${HOME}/top/here"
  run_cd top/here
  assert_pwd "${HOME}/top/here"
  ! log_lines | grep -qF "${HOME}/top" || _fail "the walk ran in an ignored dir" "$(log_lines)"
}
