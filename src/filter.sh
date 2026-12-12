__enhancd::filter::exists()
{
  # One find for all the dirs, instead of a test per dir. -H follows a
  # symlink given as an argument, as test -d does.
  command tr '\n' '\0' \
    | command xargs -0 sh -c 'exec find -H "$@" -type d -prune -print 2>/dev/null' sh
}

__enhancd::filter::interactive()
{
  local stdin="${1}"

  if [[ -z ${stdin} ]] || [[ -p /dev/stdin ]]; then
    stdin="$(command cat <&0)"
  fi

  if [[ -z ${stdin} ]]; then
    echo "no entry" >&2
    return 1
  fi

  local filter
  filter="$(__enhancd::helper::parse_filter_string "${ENHANCD_FILTER}")"

  local -i count
  count="$(echo "${stdin}" | __enhancd::command::grep -c "")"

  case "${count}" in
    1)
      if [[ -n ${stdin} ]]; then
        echo "${stdin}"
      else
        return 1
      fi
      ;;
    *)
      local selected
      selected="$(echo "${stdin}" | eval "${filter}")"
      # Cancelled in the filter
      if [[ -z ${selected} ]]; then
        return 1
      fi
      echo "${selected}"
      ;;
  esac
}

