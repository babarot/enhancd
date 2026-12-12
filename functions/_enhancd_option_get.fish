# _enhancd_option_get <opt> prints what to do with an option given to cd:
# flag, run (then the func and the format) or error (then the message).
# See the option mode of enhancd.awk. The later config.ltsv files override
# the earlier ones.
function _enhancd_option_get
    _enhancd_core option fish $argv[1] \
        "$ENHANCD_ROOT/config.ltsv" \
        "$ENHANCD_DIR/config.ltsv" \
        "$HOME/.config/enhancd/config.ltsv" </dev/null
end
