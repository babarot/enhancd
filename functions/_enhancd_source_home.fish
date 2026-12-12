function _enhancd_source_home
    if test "$ENHANCD_ENABLE_HOME" = false
        set -g _enhancd_picked "$HOME"
        return 0
    end

    _enhancd_history_pick home
end
