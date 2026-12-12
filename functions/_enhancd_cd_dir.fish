# _enhancd_cd_dir <arg> prints the dir that arg names, as the builtin cd
# finds it: arg itself, or a dir under an entry of CDPATH. It prints
# nothing when arg names no dir.
function _enhancd_cd_dir
    if test -d "$argv[1]"
        echo $argv[1]
        return 0
    end
    switch "$argv[1]"
        case '' '/*' './*' '../*'
            return 1
    end
    for entry in $CDPATH
        if test -n "$entry"; and test -d "$entry/$argv[1]"
            echo "$entry/$argv[1]"
            return 0
        end
    end
    return 1
end
