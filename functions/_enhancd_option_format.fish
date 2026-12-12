# _enhancd_option_format <format> <selected> turns the line selected from
# the output of a custom option into a path. Variables in the format, such
# as $HOME and a leading ~, are expanded first; then each % is replaced
# with the selected line, as text.
function _enhancd_option_format
    set -l format (string replace -r '^~(?=/|$)' '\$HOME' -- $argv[1])
    set format (eval printf '%s' "\"$format\"")
    string replace -a -- % "$argv[2]" "$format"
end
