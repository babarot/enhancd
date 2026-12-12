function _enhancd_cd_builtin
    set -l previous $PWD

    # in case nothing was passed in argv, default to working directory
    if test -z "$argv"
        set argv $PWD
    end

    _enhancd_cd_before
    builtin cd $argv
    set -l code $status

    # fish has no OLDPWD: keep the previous dir in dirprev, as the cd of
    # fish does, for cd - (and prevd)
    if test $code -eq 0; and test "$PWD" != "$previous"
        set -q dirprev[25]; and set -e dirprev[1]
        set -g -a dirprev $previous
        set -e dirnext
        set -g __fish_cd_direction prev
    end

    _enhancd_cd_after

    return $code
end
