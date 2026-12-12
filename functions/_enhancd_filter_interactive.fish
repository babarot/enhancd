function _enhancd_filter_interactive
    set -l stdin "$argv[1]"

    if test -z "$stdin"; or test -p /dev/stdin
        read -z stdin
    end

    # read -z keeps the trailing newline, which would be passed on as an
    # empty candidate; string collect drops it
    set stdin (printf '%s' "$stdin" | string collect)

    if test -z "$stdin"
        echo "no entry" >&2
        return 1
    end

    set -l filter (_enhancd_helper_parse_filter_string "$ENHANCD_FILTER")
    set -l count (echo "$stdin" | _enhancd_command_grep -c "")

    switch "$count"
        case '1'
            if test -n "$stdin"
                echo "$stdin"
            else
                return 1
            end

        case '*'
            set -l selected (echo "$stdin" | eval "$filter")
            if test -z "$selected"
                return 1
            end
            echo "$selected"
    end
end
