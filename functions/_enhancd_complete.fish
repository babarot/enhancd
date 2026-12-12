function _enhancd_complete
    set -g _enhancd_picked "$HOME"
    if test "$ENHANCD_ENABLE_HOME" != false
        _enhancd_history_pick home "" (_enhancd_core list "$ENHANCD_DIR/enhancd.log" </dev/null)
    end
    set -l query (_enhancd_unabbrev $_enhancd_picked)/
    if test -n "$query"
        commandline -t "$query"
    end
    commandline -f repaint
end
