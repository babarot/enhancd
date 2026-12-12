# _enhancd_option_format <format> <selected> turns the line selected from
# the output of a custom option into a path. Variables in the format, such
# as $HOME and a leading ~, are expanded first; then each % is replaced
# with the selected line, as text.
function _enhancd_option_format
    set -l format $argv[1]
    switch $format
        case '~' '~/*'
            set format '$HOME'(string sub -s 2 -- $format)
    end
    set format (eval printf '%s' "\"$format\"")
    string replace -a -- % "$argv[2]" "$format"
end
