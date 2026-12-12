# _enhancd_history_pick <kind> <query> <list>... sets the candidates from
# list (the output of list in enhancd.awk) in _enhancd_picked, and the
# missing dirs to forget after cd in _enhancd_forget. kind is history,
# home or mru (see enhancd.awk).
function _enhancd_history_pick
    set -g _enhancd_picked

    set -l kind $argv[1]
    set -l query $argv[2]
    set -e argv[1]
    set -e argv[1]
    set -l list $argv
    set -l out (
        begin
            printf '%s\n' $list
            echo
            if set -q list[1]
                printf '%s\n' $list | _enhancd_filter_exists
            end
        end | _enhancd_core narrow $kind "$PWD" "$query"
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
