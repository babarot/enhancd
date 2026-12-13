# _enhancd_history_pick <kind> <query> sets the candidates from the log in
# _enhancd_picked, and the missing dirs to forget after cd in
# _enhancd_forget. kind is history, home or mru (see enhancd.awk).
function _enhancd_history_pick
    set -g _enhancd_picked

    set -l kind $argv[1]
    set -l query $argv[2]
    set -l log "$ENHANCD_DIR/enhancd.log"
    # The list of the log goes through pipes only, never into a variable
    set -l out (
        _enhancd_core list $log </dev/null | _enhancd_filter_exists \
            | _enhancd_core narrow $kind "$PWD" $log "$query"
    )
    or return 1

    # The candidates, then an empty line and the dirs to forget, if any
    set -l sep (contains -i -- "" $out)
    if test -z "$sep"
        set -g _enhancd_picked $out
        return 0
    end
    if test $sep -gt 1
        set -g _enhancd_picked $out[1..(math $sep - 1)]
    end
    if test $sep -lt (count $out)
        set -g _enhancd_forget $out[(math $sep + 1)..-1]
    end
end
