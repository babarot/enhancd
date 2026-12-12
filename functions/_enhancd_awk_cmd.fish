# Prints the awk to run: gawk if found, else awk
function _enhancd_awk_cmd
    if type -q gawk
        echo gawk
    else
        echo awk
    end
end
