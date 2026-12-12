# _enhancd_cd_plain <arg> tells whether arg is no option and none of the
# arguments that enhancd gives a meaning (ENHANCD_ARG_*)
function _enhancd_cd_plain
    switch "$argv[1]"
        case '-*' "$ENHANCD_ARG_HYPHEN" "$ENHANCD_ARG_DOUBLE_DOT" "$ENHANCD_ARG_SINGLE_DOT"
            return 1
    end
    test -z "$ENHANCD_ARG_HOME"; or test "$argv[1]" != "$ENHANCD_ARG_HOME"
end
