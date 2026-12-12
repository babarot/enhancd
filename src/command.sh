# Returns true if the argument exists in PATH such as "which" command
__enhancd::command::which()
{
  if [[ -z ${1} ]]; then
    return 1
  fi

  type "${1}" &>/dev/null
}

# Returns gawk if found, else awk
__enhancd::command::awk()
{
  if type gawk &>/dev/null; then
    gawk ${1:+"${@}"}
  else
    command awk ${1:+"${@}"}
  fi
}

# __enhancd::core runs the awk core of enhancd (enhancd.awk)
__enhancd::core()
{
  __enhancd::command::awk -f "${ENHANCD_ROOT}/functions/enhancd/lib/enhancd.awk" -- "${@}"
}

__enhancd::command::run()
{
  local cond="${1}"
  ${SHELL:-bash} -c "${cond}"
  return ${?}
}
