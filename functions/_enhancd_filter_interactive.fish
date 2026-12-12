# _enhancd_filter_interactive [-- candidates...] lets the user pick one of
# the candidates, given as arguments after -- or else on stdin, one per line.
function _enhancd_filter_interactive
    set -l candidates
    if test "$argv[1]" = --
        # Not $argv[2..-1]: fish before 3.1 returns argv[1] for it
        set -e argv[1]
        set candidates $argv
    else
        read -z stdin
        set candidates (string split \n -- $stdin)
    end
    # Empty lines are not candidates
    set candidates (string match -v -- "" $candidates)

    switch (count $candidates)
        case 0
            echo "no entry" >&2
            return 1
        case 1
            # One candidate: there is nothing to pick
            echo $candidates[1]
            return 0
    end

    set -l filter (_enhancd_helper_parse_filter_string "$ENHANCD_FILTER")
    set -l selected (string join \n -- $candidates | eval "$filter")
    # Cancelled in the filter
    if test -z "$selected"
        return 1
    end
    echo "$selected"
end
