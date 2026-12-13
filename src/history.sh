# __enhancd::history::pick <kind> <query> sets the candidates from the log
# in _ENHANCD_PICKED, and the missing dirs to forget after cd in
# _ENHANCD_FORGET. kind is history, home or mru (see enhancd.awk).
__enhancd::history::pick()
{
  local out log="${ENHANCD_DIR}/enhancd.log"
  _ENHANCD_PICKED=""

  # The list of the log goes through pipes only: held in a variable of
  # this shell, a long one is slow to pass around. find fails when any dir
  # is missing; with pipefail set by the user, that would fail it all.
  out="$(
    {
      __enhancd::core list "${log}" </dev/null | __enhancd::filter::exists || true
    } | __enhancd::core narrow "${1}" "${PWD}" "${log}" "${2}"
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
  selected="$(__enhancd::filter::interactive "${_ENHANCD_PICKED}")" || return ${?}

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
