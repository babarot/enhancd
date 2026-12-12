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
