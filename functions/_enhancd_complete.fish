# Bound to alt+f: puts the dir picked with the filter, from the list of cd
# with no argument, on the command line
function _enhancd_complete
    set -g _enhancd_picked "$HOME"
    if test "$ENHANCD_ENABLE_HOME" != false
        _enhancd_history_pick home "" (_enhancd_core list "$ENHANCD_DIR/enhancd.log" </dev/null)
    end
    set -l selected (_enhancd_history_select)
    if test -n "$selected"
        commandline -t "$selected/"
    end
    commandline -f repaint
end
