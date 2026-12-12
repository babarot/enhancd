# Lists a path step-wisely
function _enhancd_filepath_get_parent_dirs
    if not set -q argv[1]
        set argv[1] "$PWD"
    end

    _enhancd_core parents "$argv[1]" </dev/null
end
