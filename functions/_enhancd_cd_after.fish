function _enhancd_cd_after
    set -l log "$ENHANCD_DIR/enhancd.log"
    set -l tmp "$log.$fish_pid.tmp"

    # The core writes the new log to a temporary file, which is then moved
    # over the log, so a failure or another shell never sees half a log.
    # The missing dirs found while listing are forgotten (ENHANCD_FORGET)
    if printf '%s\n' $_enhancd_forget | _enhancd_core update "$log" "$tmp" "$PWD"
        command mv -f "$tmp" "$log"
    else
        command rm -f "$tmp"
    end
    set -g _enhancd_forget

    if test -n "$ENHANCD_HOOK_AFTER_CD"
        eval "$ENHANCD_HOOK_AFTER_CD"
    end
end
