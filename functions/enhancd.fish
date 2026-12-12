function enhancd
    set -g _enhancd_picked
    set -g _enhancd_forget

    if not _enhancd_cd_ready
        if not set -q argv[1]
            _enhancd_cd_builtin "$HOME"
        else
            _enhancd_cd_builtin $argv
        end
        return $status
    end

    # A dir given as it is needs no help from the core
    if test (count $argv) -eq 1; and _enhancd_cd_plain $argv[1]
        set -l dir (_enhancd_cd_dir $argv[1])
        if test -n "$dir"
            _enhancd_cd_builtin $dir
            return $status
        end
    end

    # The core is told each argument with the dir it names, if any
    set -l facts
    for arg in $argv
        set -l dir (_enhancd_cd_dir $arg)
        set -a facts $arg "$dir"
    end
    set -l out (
        _enhancd_core args fish "$PWD" "$dirprev[-1]" \
            "$ENHANCD_DIR/enhancd.log" \
            "$ENHANCD_ROOT/config.ltsv" \
            "$ENHANCD_DIR/config.ltsv" \
            "$HOME/.config/enhancd/config.ltsv" \
            $facts </dev/null
    )
    or return 1

    # The action, the flags for the builtin cd, then what the action needs
    set -l action $out[1]
    set -l opts
    if test -n "$out[2]"
        set opts (string split ' ' -- $out[2])
    end
    set -l body $out
    set -e body[1]
    set -e body[1]
    set -l dirs

    switch "$action"
        case cd
            set dirs $body
        case pick
            _enhancd_history_pick $body
            set dirs (_enhancd_history_select)
            or return 1
        case pick-raw
            set dirs (_enhancd_filter_interactive -- $body)
            or return 1
        case current
            set dirs (_enhancd_filter_interactive -- (_enhancd_filepath_get_dirs_in_cwd))
            or return 1
        case run
            set -l selected (_enhancd_command_run "$body[1]" | _enhancd_filter_interactive)
            or return 1
            if test -n "$body[2]"
                set selected (_enhancd_option_format "$body[2]" "$selected")
            end
            set dirs $selected
        case print
            printf '%s\n' $body
            return 0
        case '*'
            printf '%s\n' $body >&2
            return 1
    end

    _enhancd_cd_builtin $opts $dirs
end
