function _enhancd_source_mru
    if test "$ENHANCD_ENABLE_HYPHEN" = false
        set -g _enhancd_picked "$OLDPWD"
        return 0
    end

    _enhancd_history_pick mru
end
