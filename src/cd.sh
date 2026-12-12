__enhancd::cd()
{
  local -i code=0
  local -a args opts
  local out action rest command format selected
  _ENHANCD_PICKED=""
  _ENHANCD_FORGET=""

  if ! __enhancd::cd::ready; then
    __enhancd::cd::builtin "${@:-$HOME}"
    return ${?}
  fi

  # Read from standard input
  if [[ -p /dev/stdin ]]; then
    # only zsh
    args+=( "$(command cat <&0 | __enhancd::filter::interactive)" )
  fi

  while (( ${#} > 0 ))
  do
    case "${1}" in
      -h | --help)
        __enhancd::option::help
        return ${?}
        ;;
      "${ENHANCD_ARG_HYPHEN}")
        # If a hyphen is passed as the argument,
        # searchs from the last 10 directory items in the log
        __enhancd::sources::mru
        args+=( "$(__enhancd::history::select)" )
        code=${?}
        break
        ;;
      "-")
        # When $ENHANCD_ARG_HYPHEN is configured,
        # this behaves like `cd -`
        args+=( "${OLDPWD}" )
        break
        ;;
      "${ENHANCD_ARG_DOUBLE_DOT}")
        # If a double-dot is passed as the argument,
        # it behaves like a zsh-bd plugin
        # In short, you can jump back to a specific directory,
        # without doing `cd ../../..`
        args+=( "$(__enhancd::filter::interactive "$(__enhancd::sources::parent_dirs)")" )
        code=${?}
        break
        ;;
      "..")
        # When $ENHANCD_ARG_DOUBLE_DOT is configured,
        # ".." is passed to builtin cd
        args+=( ".." )
        break
        ;;
      "${ENHANCD_ARG_SINGLE_DOT}")
        args+=( "$(__enhancd::filter::interactive "$(__enhancd::sources::current_dirs)")" )
        code=${?}
        break
        ;;
      ".")
        # When $ENHANCD_ARG_DOUBLE_DOT is configured,
        # ".." is passed to builtin cd
        args+=( "." )
        break
        ;;
      "${ENHANCD_ARG_HOME}")
        __enhancd::sources::home
        args+=( "$(__enhancd::history::select)" )
        code=${?}
        break
        ;;
      --)
        opts+=( "${1}" )
        shift
        __enhancd::sources::history "${1}"
        args+=( "$(__enhancd::history::select)" )
        code=${?}
        break
        ;;
      -* | --*)
        out="$(__enhancd::option::get "${1}")" || return 1
        action="${out%%$'\n'*}"
        rest="${out#*$'\n'}"
        case "${action}" in
          flag)
            opts+=( "${1}" )
            ;;
          run)
            command="${rest%%$'\n'*}"
            format=""
            if [[ ${rest} == *$'\n'* ]]; then
              format="${rest#*$'\n'}"
            fi
            selected="$(__enhancd::command::run "${command}" | __enhancd::filter::interactive)"
            code=${?}
            if [[ -n ${format} ]] && [[ -n ${selected} ]]; then
              selected="$(__enhancd::option::format "${format}" "${selected}")"
            fi
            args+=( "${selected}" )
            break
            ;;
          *)
            echo "${rest}" >&2
            return 1
            ;;
        esac
        ;;
      *)
        __enhancd::sources::history "${1}"
        args+=( "$(__enhancd::history::select)" )
        code=${?}
        ;;
    esac
    shift
  done

  case ${#args[@]} in
    0)
      __enhancd::sources::home
      args+=( "$(__enhancd::history::select)" )
      code=${?}
      ;;
  esac

  case "${code}" in
    0)
      __enhancd::cd::builtin "${opts[@]}" "${args[@]}"
      return ${?}
      ;;
    *)
      return 1
      ;;
  esac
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
