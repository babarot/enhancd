function _enhancd_cd_ready
    _enhancd_helper_parse_filter_string "$ENHANCD_FILTER" >/dev/null
    and test -s $ENHANCD_DIR/enhancd.log
end
