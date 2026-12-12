# __enhancd::option::shell prints the shell this runs in, which may not be
# the login shell in $SHELL
__enhancd::option::shell()
{
  if [[ -n ${ZSH_VERSION-} ]]; then
    echo zsh
  else
    echo bash
  fi
}

# __enhancd::option::get <opt> prints what to do with an option given to
# cd: flag, run (then the func and the format) or error (then the
# message). See the option mode of enhancd.awk. The later config.ltsv
# files override the earlier ones.
__enhancd::option::get()
{
  __enhancd::core option "$(__enhancd::option::shell)" "${1}" \
    "${ENHANCD_ROOT}/functions/enhancd/config.ltsv" \
    "${ENHANCD_DIR}/config.ltsv" \
    "${HOME}/.config/enhancd/config.ltsv" </dev/null
}

__enhancd::option::help()
{
  __enhancd::core help "$(__enhancd::option::shell)" \
    "${ENHANCD_ROOT}/functions/enhancd/config.ltsv" \
    "${ENHANCD_DIR}/config.ltsv" \
    "${HOME}/.config/enhancd/config.ltsv" </dev/null
}

# __enhancd::option::format <format> <selected> turns the line selected
# from the output of a custom option into a path. Variables in the format,
# such as $HOME and a leading ~, are expanded first; then each % is
# replaced with the selected line, as text.
__enhancd::option::format()
{
  local format="${1}" result="" rest
  case "${format}" in
    "~" | "~/"*)
      format="\${HOME}${format#?}"
      ;;
  esac
  format="$(eval "printf '%s' \"${format}\"")"
  rest="${format}"
  while [[ ${rest} == *%* ]]
  do
    result="${result}${rest%%\%*}${2}"
    rest="${rest#*\%}"
  done
  echo "${result}${rest}"
}
