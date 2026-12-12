# __enhancd::history::pick <kind> [query] sets the candidates from the log
# in _ENHANCD_PICKED, and the missing dirs to forget after cd in
# _ENHANCD_FORGET. kind is history, home or mru (see enhancd.awk).
__enhancd::history::pick()
{
  local list out
  _ENHANCD_PICKED=""

  list="$(__enhancd::core list "${ENHANCD_DIR}/enhancd.log" </dev/null)" || return 1
  out="$(
    {
      printf '%s\n\n' "${list}"
      # find fails when any dir is missing; with pipefail set by the
      # user, that would fail the whole pipeline
      if [[ -n ${list} ]]; then
        printf '%s\n' "${list}" | __enhancd::filter::exists || true
      fi
    } | __enhancd::core narrow "${1}" "${PWD}" "${2:-}"
  )" || return 1

  # The candidates, then an empty line and the dirs to forget, if any
  case "${out}" in
    $'\n'*)
      _ENHANCD_FORGET="${out#$'\n'}"
      ;;
    *$'\n\n'*)
      _ENHANCD_PICKED="${out%%$'\n\n'*}"
      _ENHANCD_FORGET="${out#*$'\n\n'}"
      ;;
    *)
      _ENHANCD_PICKED="${out}"
      ;;
  esac
}

# __enhancd::history::select prints the dir picked from _ENHANCD_PICKED
__enhancd::history::select()
{
  local selected

  if [[ -z ${_ENHANCD_PICKED} ]]; then
    echo "no entry" >&2
    return 1
  fi
  selected="$(printf '%s\n' "${_ENHANCD_PICKED}" | __enhancd::filter::interactive)" || return ${?}

  # ENHANCD_USE_ABBREV shows HOME as ~ in the candidates
  if ${ENHANCD_USE_ABBREV}; then
    case "${selected}" in
      "~" | "~/"*)
        selected="${HOME}${selected#\~}"
        ;;
    esac
  fi
  echo "${selected}"
}
