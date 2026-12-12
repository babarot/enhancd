# Shared setup for the behavior tests.
#
# Each test runs enhancd the way a user does: it starts a real shell
# (TEST_SHELL: bash, zsh or fish, or a path to one), loads the plugin,
# and types `cd ...`. The tests only look at what a user could see:
# where the shell ended up, what the filter was offered, what was printed,
# and what was written to the log. So they keep working when the
# implementation behind `cd` is replaced.
#
# Isolation:
#   - HOME, ENHANCD_DIR and XDG dirs point into a per-test sandbox.
#   - The shell gets a clean environment (env -i) with only the variables
#     the test sets, so the developer's own ENHANCD_* settings do not leak in.
#   - PATH is a directory of symlinks to the few tools enhancd needs, so an
#     installed fd, fzf or peco cannot change the result. The interactive
#     filter is test/bin/enhancd-test-filter.

bats_require_minimum_version 1.5.0

# A broken change can make `cd` hang (e.g. waiting on a filter); fail instead.
: "${BATS_TEST_TIMEOUT:=20}"

TEST_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${TEST_ROOT}/.." && pwd)"

TEST_SHELL="${TEST_SHELL:-bash}"
TEST_SHELL_PATH="$(command -v "${TEST_SHELL}")" || {
  echo "TEST_SHELL '${TEST_SHELL}' not found" >&2
  exit 1
}
TEST_SHELL_NAME="$(basename "${TEST_SHELL_PATH}")"

# Tools that enhancd (and the stub filter) call.
_tools=(cat cut dirname echo env find grep head mkdir mv printf rm sh touch tr xargs)

# enhancd prefers gawk and falls back to awk. TEST_AWK names the command to
# provide as awk instead (awk, mawk, ...); gawk is then left out, so that
# enhancd runs on that awk alone. By default both awk and gawk are provided.
TEST_AWK="${TEST_AWK:-}"

_make_path() {
  local dir="$1" tool src
  mkdir -p "${dir}"
  for tool in "${_tools[@]}"; do
    src="$(type -P "${tool}")" && ln -sf "${src}" "${dir}/${tool}"
  done
  if [[ -n ${TEST_AWK} ]]; then
    ln -sf "$(type -P "${TEST_AWK}")" "${dir}/awk"
  else
    ln -sf "$(type -P awk)" "${dir}/awk"
    if src="$(type -P gawk)"; then
      ln -sf "${src}" "${dir}/gawk"
    fi
  fi
  ln -sf "${TEST_SHELL_PATH}" "${dir}/${TEST_SHELL_NAME}"
  ln -sf "${TEST_ROOT}/bin/enhancd-test-filter" "${dir}/enhancd-test-filter"
}

setup() {
  local var
  for var in $(compgen -v ENHANCD_); do
    unset "${var}"
  done
  unset ENHANCD_TEST_PICK

  # macOS hands out /var/... which is a symlink to /private/var/...
  SANDBOX="$(cd -P "${BATS_TEST_TMPDIR}" && pwd)"
  export HOME="${SANDBOX}/home"
  STATE="${SANDBOX}/state"
  TEST_PATH="${SANDBOX}/path"
  mkdir -p "${HOME}" "${STATE}"
  _make_path "${TEST_PATH}"

  export ENHANCD_DIR="${HOME}/.enhancd"
  export ENHANCD_FILTER="enhancd-test-filter"

  START_DIR="${HOME}"
  OLD_DIR=""
  CD_STDIN=""
  CD_CMD="cd"
}

# make_dirs creates directories under HOME.
make_dirs() {
  local d
  for d in "$@"; do
    mkdir -p "${HOME}/${d}"
  done
}

# seed_log writes the visit log, oldest first, as enhancd keeps it.
seed_log() {
  mkdir -p "${ENHANCD_DIR}"
  printf '%s\n' "$@" >"${ENHANCD_DIR}/enhancd.log"
}

# run_cd runs `cd "$@"` in a fresh TEST_SHELL with enhancd loaded.
# Set START_DIR, OLD_DIR, CD_STDIN or CD_CMD before calling it.
# After it: $status, $output (stdout), $stderr, and the helpers below.
run_cd() {
  rm -f "${STATE}/pwd" "${STATE}/candidates" "${STATE}/filter_calls"
  run --separate-stderr _cd_exec "$@"
}

_cd_env() {
  local var
  local -a vars=(
    "HOME=${HOME}"
    "PATH=${TEST_PATH}"
    "SHELL=${TEST_SHELL_PATH}"
    "LANG=${TEST_LANG:-C}"
    "XDG_CONFIG_HOME=${SANDBOX}/xdg/config"
    "XDG_DATA_HOME=${SANDBOX}/xdg/data"
    "XDG_CACHE_HOME=${SANDBOX}/xdg/cache"
    "ENHANCD_TEST_STATE=${STATE}"
    "REPO_ROOT=${REPO_ROOT}"
    "START_DIR=${START_DIR}"
    "OLD_DIR=${OLD_DIR:-${START_DIR}}"
  )
  # Not CDPATH itself: it would change the cd that bats runs
  if [[ -n ${TEST_CDPATH:-} ]]; then
    vars+=("CDPATH=${TEST_CDPATH}")
  fi
  # fish users keep their settings in universal variables (see _cd_exec_fish).
  for var in $(compgen -v ENHANCD_); do
    if [[ ${TEST_SHELL_NAME} != fish || ${var} == ENHANCD_TEST_* ]]; then
      vars+=("${var}=${!var}")
    fi
  done
  printf '%s\0' "${vars[@]}"
}

_cd_exec() {
  local -a vars
  local var
  while IFS= read -r -d '' var; do
    vars+=("${var}")
  done < <(_cd_env)

  case "${TEST_SHELL_NAME}" in
    fish) _cd_exec_fish "$@" ;;
    *) _cd_exec_posix "$@" ;;
  esac
}

# _run_shell runs the given command with the test environment, feeding it
# CD_STDIN through a pipe when set.
_run_shell() {
  if [[ -n ${CD_STDIN} ]]; then
    printf '%s\n' "${CD_STDIN}" | env -i "${vars[@]}" "$@"
  else
    env -i "${vars[@]}" "$@" </dev/null
  fi
}

# bash and zsh: source init.sh, then run the command. The command is in a
# file sourced after init.sh, because an alias is only expanded in code
# parsed after it was defined.
_cd_exec_posix() {
  local -a opts=()
  case "${TEST_SHELL_NAME}" in
    bash*) opts=(--noprofile --norc) ;;
    zsh*) opts=(-f) ;;
  esac
  printf '%s "$@"\n' "${CD_CMD}" >"${STATE}/drive"
  _run_shell "${TEST_SHELL_PATH}" "${opts[@]}" -c '
    shopt -s expand_aliases 2>/dev/null
    builtin cd "$OLD_DIR" && builtin cd "$START_DIR" || exit 99
    source "$REPO_ROOT/init.sh"
    source "$ENHANCD_TEST_STATE/drive" "$@"
    code=$?
    echo "$PWD" >"$ENHANCD_TEST_STATE/pwd"
    exit $code' enhancd-test "$@"
}

# fish: replay what a user does. One fish installs the plugin (the
# enhancd_install event sets the defaults as universal variables) and the
# user sets their own with `set -U`; then a new fish starts, which loads
# conf.d/enhancd.fish, and runs the command. --no-config is not used, as it
# keeps universal variables from being saved; XDG_CONFIG_HOME points into
# the sandbox, so no user config is read.
_cd_exec_fish() {
  local name value
  {
    for name in $(compgen -v ENHANCD_); do
      [[ ${name} == ENHANCD_TEST_* ]] && continue
      value="${!name//\\/\\\\}"
      value="${value//\'/\\\'}"
      printf "set -Ux %s '%s'\n" "${name}" "${value}"
    done
  } >"${STATE}/settings.fish"
  printf '%s $enhancd_test_args\n' "${CD_CMD}" >"${STATE}/drive"

  env -i "${vars[@]}" "${TEST_SHELL_PATH}" -c '
    set -g fish_function_path $REPO_ROOT/functions $fish_function_path
    source $REPO_ROOT/conf.d/enhancd.fish
    emit enhancd_install
    source $ENHANCD_TEST_STATE/settings.fish' </dev/null >/dev/null 2>&1 || return 98

  # $argv is passed through a variable: `source file -x` would read -x as
  # an option of source itself.
  _run_shell "${TEST_SHELL_PATH}" -c '
    set -g fish_function_path $REPO_ROOT/functions $fish_function_path
    source $REPO_ROOT/conf.d/enhancd.fish
    builtin cd $OLD_DIR; and builtin cd $START_DIR; or exit 99
    # fish has no OLDPWD; its own cd keeps the previous dir in dirprev
    set -g dirprev $OLD_DIR
    set -g enhancd_test_args $argv
    source $ENHANCD_TEST_STATE/drive
    set -l code $status
    echo $PWD >$ENHANCD_TEST_STATE/pwd
    exit $code' -- "$@"
}

# --- inspecting the result ---------------------------------------------------

cd_pwd() { cat "${STATE}/pwd" 2>/dev/null; }

# candidates prints what the filter was offered. Trailing empty lines are
# dropped; a dedicated test checks that none are offered.
candidates() {
  [[ -f ${STATE}/candidates ]] || return 0
  awk '{ lines[NR] = $0 } $0 != "" { last = NR } END { for (i = 1; i <= last; i++) print lines[i] }' \
    "${STATE}/candidates" 2>/dev/null
}

filter_calls() { cat "${STATE}/filter_calls" 2>/dev/null || echo 0; }

log_lines() { cat "${ENHANCD_DIR}/enhancd.log" 2>/dev/null; }

_fail() {
  printf '%s\n' "$@" >&2
  printf -- '--- stdout ---\n%s\n--- stderr ---\n%s\n' "${output}" "${stderr}" >&2
  return 1
}

assert_status() {
  [[ ${status} -eq $1 ]] || _fail "expected status $1, got ${status}"
}

assert_pwd() {
  [[ $(cd_pwd) == "$1" ]] || _fail "expected pwd: $1" "actual pwd:   $(cd_pwd)"
}

# assert_candidates compares the lines the filter was offered with its
# arguments, in order.
assert_candidates() {
  local expected actual
  expected="$(printf '%s\n' "$@")"
  actual="$(candidates)"
  [[ ${actual} == "${expected}" ]] ||
    _fail "candidates differ" "--- expected ---" "${expected}" "--- actual ---" "${actual}"
}

assert_filter_not_called() {
  [[ $(filter_calls) -eq 0 ]] ||
    _fail "filter was called, offered:" "$(candidates)"
}

assert_log_contains() {
  local line
  for line in "$@"; do
    log_lines | grep -qxF -- "${line}" ||
      _fail "log lacks: ${line}" "--- log ---" "$(log_lines)"
  done
}

assert_log_last() {
  [[ $(log_lines | tail -n 1) == "$1" ]] ||
    _fail "expected last log line: $1" "--- log ---" "$(log_lines)"
}

assert_stderr_empty() {
  [[ -z ${stderr} ]] || _fail "expected empty stderr"
}

# --- shell-specific expectations ---------------------------------------------

is_shell() {
  local s
  for s in "$@"; do
    [[ ${TEST_SHELL_NAME} == "${s}"* ]] && return 0
  done
  return 1
}

# only_on skips the test unless TEST_SHELL is one of the given shells,
# for behavior that only exists there (piping in zsh, cd -P in bash/zsh).
only_on() {
  is_shell "$@" || skip "only on $*"
}

# known_bug skips the test on the given shells. The test states how enhancd
# should behave; the reason says what goes wrong, with the issue if there is one.
#   known_bug fish "help is not shown (#233)"
# With RUN_KNOWN_BUGS=1 nothing is skipped, to check which still fail.
known_bug() {
  [[ -n ${RUN_KNOWN_BUGS:-} ]] && return 0
  local reason="${!#}"
  local -a shells=("${@:1:$#-1}")
  if [[ ${#shells[@]} -eq 0 ]] || is_shell "${shells[@]}"; then
    skip "known bug: ${reason}"
  fi
}
