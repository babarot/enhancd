function _enhancd_cd_after
    set -l log "$ENHANCD_DIR/enhancd.log"
    set -l tmp "$log.$fish_pid.tmp"

    # The core writes the new log to a temporary file, which is then moved
    # over the log, so a failure or another shell never sees half a log.
    # A setting may be a fish list; the core takes colon-separated values.
    if env ENHANCD_LOG_LIMIT="$ENHANCD_LOG_LIMIT" \
            ENHANCD_IGNORE=(string join : -- $ENHANCD_IGNORE) \
            ENHANCD_FORGET=(string join : -- $ENHANCD_FORGET) \
            (_enhancd_awk_cmd) -f "$ENHANCD_ROOT/lib/enhancd.awk" \
            -- update "$log" "$tmp" "$PWD" </dev/null
        command mv -f "$tmp" "$log"
    else
        command rm -f "$tmp"
    end

    if test -n "$ENHANCD_HOOK_AFTER_CD"
        eval "$ENHANCD_HOOK_AFTER_CD"
    end
end
