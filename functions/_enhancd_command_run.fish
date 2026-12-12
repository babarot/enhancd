# Runs a command from config.ltsv with $SHELL, as in bash and zsh
function _enhancd_command_run
    set -l sh $SHELL
    if test -z "$sh"
        set sh fish
    end
    $sh -c $argv[1]
end
