# Prints the dirs on stdin that exist, with one find for all of them.
# -H follows a symlink given as an argument, as test -d does.
function _enhancd_filter_exists
    command tr '\n' '\0' \
        | command xargs -0 sh -c 'exec find -H "$@" -type d -prune -print 2>/dev/null' sh
end
