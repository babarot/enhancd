__enhancd::sources::parent_dirs()
{
  if ! ${ENHANCD_ENABLE_DOUBLE_DOT}; then
    echo ".."
    return 0
  fi

  __enhancd::filepath::get_parent_dirs "${PWD}"
}

__enhancd::sources::current_dirs()
{
  if ! ${ENHANCD_ENABLE_SINGLE_DOT}; then
    echo "."
    return 0
  fi

  __enhancd::filepath::get_dirs_in_cwd
}

__enhancd::sources::mru()
{
  if ! ${ENHANCD_ENABLE_HYPHEN}; then
    _ENHANCD_PICKED="${OLDPWD}"
    return 0
  fi

  __enhancd::history::pick mru
}

__enhancd::sources::home()
{
  if ! ${ENHANCD_ENABLE_HOME}; then
    _ENHANCD_PICKED="${HOME}"
    return 0
  fi

  __enhancd::history::pick home
}

__enhancd::sources::history()
{
  local dir="${1}" found
  _ENHANCD_PICKED=""

  if [[ -d ${dir} ]]; then
    _ENHANCD_PICKED="${dir}"
    return 0
  fi

  if [[ -n $CDPATH  ]]; then
    if found="$(__enhancd::command::awk -f "${ENHANCD_ROOT}/functions/enhancd/lib/cdpath.awk" -v cdpath="${CDPATH}" -v dir="${dir}")"; then
      _ENHANCD_PICKED="${found}"
      return 0
    fi
  fi

  __enhancd::history::pick history "${dir}"
}
