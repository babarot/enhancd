function _enhancd_complete
    _enhancd_source_home
    set -l query (_enhancd_unabbrev $_enhancd_picked)/
    if test -n "$query"
        commandline -t "$query"
    end
    commandline -f repaint
end
