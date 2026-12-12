function _enhancd_source_history
    set -l dir "$argv[1]"
    set -g _enhancd_picked

    if test -d "$dir"
        set -g _enhancd_picked "$dir"
        return 0
    end

    if test -n "$CDPATH"
        set -l found (_enhancd_command_awk \
            -f "$ENHANCD_ROOT/lib/cdpath.awk" \
            -v cdpath=(string join : -- $CDPATH) \
            -v dir="$dir")
        and set -g _enhancd_picked $found
        and return 0
    end

    _enhancd_history_pick history "$dir"
end
