__enhancd::filepath::get_dirs_in_cwd()
{
  # https://github.com/sharkdp/fd gives better results than find. Debian and
  # Ubuntu install it as fdfind. Look for the executable only, past aliases
  # and functions: users often have `alias fd=fdfind`, or an alias of fd
  # with their own options.
  local fd exe
  for fd in fd fdfind; do
    # The shell may remember a path that has gone since: check it is there
    if [[ -n ${ZSH_VERSION} ]]; then
      exe="$(whence -p "${fd}")"
    else
      exe="$(type -P "${fd}")"
    fi
    if [[ -n ${exe} && -x ${exe} ]]; then
      "${exe}" --type d --hidden -E .git
      return ${?}
    fi
  done

  # https://unix.stackexchange.com/questions/611685/finding-all-directories-except-hidden-ones
  # cut is needed fot triming "./" from the output
  LC_ALL=C command find . ! -name . \( -name '.*' -prune -o -type d -print \) | cut -c3-
}
