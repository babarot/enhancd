# Prints the dir picked from _enhancd_picked
function _enhancd_history_select
    if not set -q _enhancd_picked[1]
        echo "no entry" >&2
        return 1
    end

    set -l selected (string join \n -- $_enhancd_picked | _enhancd_filter_interactive)
    or return 1

    _enhancd_unabbrev $selected
end
