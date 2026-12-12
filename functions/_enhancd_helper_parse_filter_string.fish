# Prints the first command of a list joined by colons that is found in PATH
function _enhancd_helper_parse_filter_string
    for item in (string split ':' -- (string join ':' -- $argv[1]))
        if _enhancd_command_which (string replace -r ' .*' '' -- $item)
            echo $item
            return 0
        end
    end
    return 1
end
