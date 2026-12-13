__enhancd::filter::exists()
{
  # One find for all the dirs, instead of a test per dir. -H follows a
  # symlink given as an argument, as test -d does. GNU xargs runs the
  # command even with no input, and GNU find with no dir looks in .
  command tr '\n' '\0' \
    | command xargs -0 sh -c '[ "$#" -gt 0 ] || exit 0; exec find -H "$@" -type d -prune -print 2>/dev/null' sh
}

# __enhancd::filter::interactive [candidates] lets the user pick one of the
# candidates (one per line), given as the argument or else on stdin.
__enhancd::filter::interactive()
{
  local stdin

  if (( ${#} > 0 )); then
    stdin="${1}"
  else
    stdin="$(command cat <&0)"
  fi

  if [[ -z ${stdin} ]]; then
    echo "no entry" >&2
    return 1
  fi

  # One candidate: there is nothing to pick
  case "${stdin}" in
    *$'\n'*)
      ;;
    *)
      echo "${stdin}"
      return 0
      ;;
  esac

  local filter selected
  filter="$(__enhancd::helper::parse_filter_string "${ENHANCD_FILTER}")"
  selected="$(echo "${stdin}" | eval "${filter}")"

  # Cancelled in the filter
  if [[ -z ${selected} ]]; then
    return 1
  fi
  echo "${selected}"
}

