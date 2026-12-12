function enhancd
    set -l arg
    set -l args
    set -l opts
    set -l code 0
    set -g _enhancd_picked
    set -g _enhancd_forget

    if not _enhancd_cd_ready
        if not set -q argv[1]
            _enhancd_cd_builtin "$HOME"
        else
            _enhancd_cd_builtin "$argv"
        end
        return $status
    end

    # set indice to the first element
    set -l i 1

    while [ $i -le (count $argv) ]
        switch $argv[$i]
            case -h --help
                _enhancd_option_help
                return $status

            case "$ENHANCD_ARG_HYPHEN"
                # If a hyphen is passed as the argument,
                # searchs from the last 10 directory items in the log
                _enhancd_source_mru
                set -a args (_enhancd_history_select)
                set code $status

            case '-'
                set -a args "$OLDPWD"

            case "$ENHANCD_ARG_DOUBLE_DOT"
                set -a args (_enhancd_filter_interactive -- (_enhancd_source_parent_dirs))
                set code $status

            case '..'
                set -a args ".."

            case "$ENHANCD_ARG_SINGLE_DOT"
                set -a args (_enhancd_filter_interactive -- (_enhancd_sources_current_dirs))
                set code $status

            case '.'
                set -a args "."

            case "$ENHANCED_HOME_ARG"
                _enhancd_source_home
                set -a args (_enhancd_history_select)
                set code $status

            case '--'
                set -a opts "$argv[1]"
                _enhancd_source_history "$argv[2]"
                set -a args (_enhancd_history_select)
                set code $status

            case '-*'
                set -l out (_enhancd_option_get $argv[$i])
                or return 1
                switch "$out[1]"
                    case flag
                        set -a opts $argv[$i]
                    case run
                        set -l command $out[2]
                        set -l format $out[3]
                        set -l selected (_enhancd_command_run "$command" | _enhancd_filter_interactive)
                        set code $status
                        if test -n "$format"; and test -n "$selected"
                            set selected (_enhancd_option_format "$format" "$selected")
                        end
                        set -a args $selected
                        break
                    case '*'
                        printf '%s\n' $out[2] >&2
                        return 1
                end

            case '*'
                _enhancd_source_history "$argv[1]"
                set -a args (_enhancd_history_select)
                set code $status

        end
        set i (math "$i + 1")
    end

    switch (count $argv)
        case '0'
            _enhancd_source_home
            set -a args (_enhancd_history_select)
            set code $status
    end

    switch "$code"
        case '0'
            _enhancd_cd_builtin $opts $args
            return $status
        case '*'
            return 1
    end
end
