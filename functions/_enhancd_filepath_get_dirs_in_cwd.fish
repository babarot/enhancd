function _enhancd_filepath_get_dirs_in_cwd
    # https://github.com/sharkdp/fd gives better results than find. Debian
    # and Ubuntu install it as fdfind. Only an executable counts: users often
    # have `alias fd=fdfind`, a function that `command` does not run.
    for fd in fd fdfind
        if command -q $fd
            command $fd --type d --hidden -E .git
            return $status
        end
    end

    # https://unix.stackexchange.com/questions/611685/finding-all-directories-except-hidden-ones
    # cut is needed fot triming "./" from the output
    LC_ALL=C command find . ! -name . \( -name '.*' -prune -o -type d -print \) | cut -c3-
end
