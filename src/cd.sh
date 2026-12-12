__enhancd::cd()
{
  local -a facts opts dirs
  local arg out action flags body kind query selected command format
  local shell=bash
  _ENHANCD_PICKED=""
  _ENHANCD_FORGET=""

  if ! __enhancd::cd::ready; then
    __enhancd::cd::builtin "${@:-$HOME}"
    return ${?}
  fi

  # Paths piped to cd (only zsh runs cd in this shell in a pipe)
  if [[ -p /dev/stdin ]]; then
    selected="$(command cat <&0 | __enhancd::filter::interactive)" || return 1
    __enhancd::cd::builtin "${selected}"
    return ${?}
  fi

  # A dir given as it is needs no help from the core
  if [[ ${#} -eq 1 ]] && __enhancd::cd::plain "${1}" && __enhancd::cd::dir "${1}"; then
    __enhancd::cd::builtin "${_ENHANCD_DIR}"
    return ${?}
  fi

  # The shell this runs in, which may not be the login shell in $SHELL
  if [[ -n ${ZSH_VERSION-} ]]; then
    shell=zsh
  fi

  # The core is told each argument with the dir it names, if any
  for arg in "${@}"
  do
    __enhancd::cd::dir "${arg}"
    facts+=( "${arg}" "${_ENHANCD_DIR}" )
  done
  out="$(
    __enhancd::core args "${shell}" "${PWD}" "${OLDPWD-}" \
      "${ENHANCD_DIR}/enhancd.log" \
      "${ENHANCD_ROOT}/functions/enhancd/config.ltsv" \
      "${ENHANCD_DIR}/config.ltsv" \
      "${HOME}/.config/enhancd/config.ltsv" \
      ${facts[@]+"${facts[@]}"} </dev/null
  )" || return 1

  # The action, the flags for the builtin cd, then what the action needs
  __enhancd::cd::line "${out}"; action="${_ENHANCD_LINE}"
  __enhancd::cd::line "${_ENHANCD_REST}"; flags="${_ENHANCD_LINE}"
  body="${_ENHANCD_REST}"
  while [[ -n ${flags} ]]
  do
    opts+=( "${flags%% *}" )
    case "${flags}" in
      *" "*) flags="${flags#* }" ;;
      *) flags="" ;;
    esac
  done

  case "${action}" in
    cd)
      while [[ -n ${body} ]]
      do
        __enhancd::cd::line "${body}"
        dirs+=( "${_ENHANCD_LINE}" )
        body="${_ENHANCD_REST}"
      done
      ;;
    pick)
      __enhancd::cd::line "${body}"; kind="${_ENHANCD_LINE}"
      __enhancd::cd::line "${_ENHANCD_REST}"; query="${_ENHANCD_LINE}"
      __enhancd::history::pick "${kind}" "${query}" "${_ENHANCD_REST}"
      dirs=( "$(__enhancd::history::select)" ) || return 1
      ;;
    pick-raw)
      dirs=( "$(__enhancd::filter::interactive "${body}")" ) || return 1
      ;;
    current)
      dirs=( "$(__enhancd::filter::interactive "$(__enhancd::filepath::get_dirs_in_cwd)")" ) || return 1
      ;;
    run)
      __enhancd::cd::line "${body}"; command="${_ENHANCD_LINE}"; format="${_ENHANCD_REST}"
      selected="$(__enhancd::command::run "${command}" | __enhancd::filter::interactive)" || return 1
      if [[ -n ${format} ]]; then
        selected="$(__enhancd::option::format "${format}" "${selected}")"
      fi
      dirs=( "${selected}" )
      ;;
    print)
      printf '%s\n' "${body}"
      return 0
      ;;
    *)
      printf '%s\n' "${body}" >&2
      return 1
      ;;
  esac

  __enhancd::cd::builtin ${opts[@]+"${opts[@]}"} ${dirs[@]+"${dirs[@]}"}
}

# __enhancd::cd::line <text> sets _ENHANCD_LINE to the first line of text,
# and _ENHANCD_REST to the lines after it
__enhancd::cd::line()
{
  case "${1}" in
    *$'\n'*)
      _ENHANCD_LINE="${1%%$'\n'*}"
      _ENHANCD_REST="${1#*$'\n'}"
      ;;
    *)
      _ENHANCD_LINE="${1}"
      _ENHANCD_REST=""
      ;;
  esac
}

# __enhancd::cd::plain <arg> tells whether arg is no option and none of
# the arguments that enhancd gives a meaning (ENHANCD_ARG_*)
__enhancd::cd::plain()
{
  case "${1}" in
    -* | "${ENHANCD_ARG_HYPHEN}" | "${ENHANCD_ARG_DOUBLE_DOT}" | "${ENHANCD_ARG_SINGLE_DOT}")
      return 1
      ;;
  esac
  [[ -z ${ENHANCD_ARG_HOME} || ${1} != "${ENHANCD_ARG_HOME}" ]]
}

# __enhancd::cd::dir <arg> sets _ENHANCD_DIR to the dir that arg names, as
# the builtin cd finds it: arg itself, or a dir under an entry of CDPATH.
# It is empty when arg names no dir.
__enhancd::cd::dir()
{
  local rest entry
  _ENHANCD_DIR=""
  if [[ -d ${1} ]]; then
    _ENHANCD_DIR="${1}"
    return 0
  fi
  case "${1}" in
    "" | /* | ./* | ../*)
      return 1
      ;;
  esac
  rest="${CDPATH-}"
  while [[ -n ${rest} ]]
  do
    entry="${rest%%:*}"
    case "${rest}" in
      *:*) rest="${rest#*:}" ;;
      *) rest="" ;;
    esac
    if [[ -n ${entry} && -d ${entry}/${1} ]]; then
      _ENHANCD_DIR="${entry}/${1}"
      return 0
    fi
  done
  return 1
}

__enhancd::cd::builtin()
{
  local -i code=0

  __enhancd::cd::before
  builtin cd "${@}"
  code=${?}
  __enhancd::cd::after

  return ${code}
}

__enhancd::cd::before()
{
  :
}

__enhancd::cd::after()
{
  local log="${ENHANCD_DIR}/enhancd.log"
  local tmp="${log}.$$.tmp"

  # The core writes the new log to a temporary file, which is then moved
  # over the log, so a failure or another shell never sees half a log
  # The missing dirs found while listing are forgotten (ENHANCD_FORGET)
  if printf '%s' "${_ENHANCD_FORGET}" | __enhancd::core update "${log}" "${tmp}" "${PWD}"; then
    command mv -f "${tmp}" "${log}"
  else
    command rm -f "${tmp}"
  fi
  _ENHANCD_FORGET=""

  if [[ -n ${ENHANCD_HOOK_AFTER_CD} ]]; then
    eval "${ENHANCD_HOOK_AFTER_CD}"
  fi
}

__enhancd::cd::ready()
{
  __enhancd::helper::parse_filter_string "${ENHANCD_FILTER}" \
  &>/dev/null && [[ -s ${ENHANCD_DIR}/enhancd.log ]]
  return ${?}
}
