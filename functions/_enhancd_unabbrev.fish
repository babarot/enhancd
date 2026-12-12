# ENHANCD_USE_ABBREV shows HOME as ~ in the candidates: turn it back
function _enhancd_unabbrev
    for dir in $argv
        if test "$ENHANCD_USE_ABBREV" = true
            and string match -q -r '^~(/|$)' -- $dir
            set dir "$HOME"(string sub -s 2 -- $dir)
        end
        echo $dir
    end
end
