#!/usr/bin/env bats
# What cd writes to the log.

load test_helper

@test "cd records the new dir as the newest entry" {
  known_bug fish "a single candidate reaches cd with an extra empty argument (#221)"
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
  known_bug fish "a single candidate reaches cd with an extra empty argument (#221)"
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
  known_bug fish "a single candidate reaches cd with an extra empty argument (#221)"
  make_dirs top/here x
  seed_log "${HOME}/x"
  run_cd top/here
  assert_status 0
  assert_stderr_empty
}

@test "the first visit to a dir also records its sub dirs and its siblings" {
  known_bug fish "a single candidate reaches cd with an extra empty argument (#221)"
  make_dirs top/here/child top/sibling top/.hidden x
  seed_log "${HOME}/x"
  run_cd top/here
  assert_log_contains "${HOME}/top/here/child" "${HOME}/top/sibling"
  ! log_lines | grep -qF "${HOME}/top/.hidden" || _fail "hidden dir recorded" "$(log_lines)"
}

@test "a later visit does not record the neighbours again" {
  known_bug fish "a single candidate reaches cd with an extra empty argument (#221)"
  known_bug fish "the neighbours are recorded on every cd"
  make_dirs top/here x
  seed_log "${HOME}/x" "${HOME}/top/here"
  make_dirs top/new
  run_cd top/here
  assert_pwd "${HOME}/top/here"
  ! log_lines | grep -qxF "${HOME}/top/new" || _fail "top/new recorded" "$(log_lines)"
}

@test "ENHANCD_HOOK_AFTER_CD runs in the new dir after cd" {
  known_bug fish "a single candidate reaches cd with an extra empty argument (#221)"
  make_dirs a b
  seed_log "${HOME}/a"
  export ENHANCD_HOOK_AFTER_CD='pwd >"$ENHANCD_TEST_STATE/hook"'
  run_cd b
  [[ $(cat "${STATE}/hook" 2>/dev/null) == "${HOME}/b" ]] || _fail "hook did not run in b"
}
