# Runs the awk core of enhancd (enhancd.awk).
# A setting may be a fish list, or not exported: pass each one explicitly.
function _enhancd_core
    env ENHANCD_LOG_LIMIT="$ENHANCD_LOG_LIMIT" \
        ENHANCD_HYPHEN_NUM="$ENHANCD_HYPHEN_NUM" \
        ENHANCD_USE_ABBREV="$ENHANCD_USE_ABBREV" \
        _ENHANCD_VERSION="$_ENHANCD_VERSION" \
        ENHANCD_IGNORE=(string join : -- $ENHANCD_IGNORE) \
        ENHANCD_FORGET=(string join : -- $ENHANCD_FORGET) \
        (_enhancd_awk_cmd) -f "$ENHANCD_ROOT/lib/enhancd.awk" -- $argv
end
