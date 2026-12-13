# Sourced by every tape, in bash or zsh, before the recording shows.
# It makes up a HOME with a few projects, a log of the dirs visited there,
# and a custom option, then loads enhancd from the repository mounted at
# /enhancd. Nothing from the machine that records is shown.

export HOME=/home/you
export ENHANCD_DIR="${HOME}/.enhancd"
export ENHANCD_FILTER=fzf
export FZF_DEFAULT_OPTS="--height=50% --reverse --info=inline --prompt='> ' --color=16,fg+:-1:bold,bg+:-1,hl:magenta,hl+:magenta,prompt:blue,pointer:red,info:bright-black"
export PATH="${HOME}/bin:${PATH}"

demo_dirs=(
  Documents
  Downloads
  notes
  src/github.com/example/api/cmd/server
  src/github.com/example/api/internal/store
  src/github.com/example/api/internal/handler
  src/github.com/example/api/docs
  src/github.com/example/web/src/components
  src/github.com/example/web/public
  src/github.com/example/cli/cmd
  src/github.com/example/cli/docs
  src/github.com/acme/infra/terraform/modules/network
  src/github.com/acme/dotfiles/nvim
)
for d in "${demo_dirs[@]}"; do
  mkdir -p "${HOME}/${d}"
done

# The log, oldest first, holds every dir of the tree, so that the first
# visit to a dir finds nothing new to add near it
mkdir -p "${ENHANCD_DIR}"
(
  builtin cd "${HOME}" || exit 1
  find . -mindepth 1 -type d ! -path './.*' ! -path './bin*' | LC_ALL=C sort -r | sed "s|^\.|${HOME}|"
  echo "${HOME}"
  printf '%s\n' \
    "${HOME}/src/github.com/acme/dotfiles" \
    "${HOME}/src/github.com/example/cli" \
    "${HOME}/src/github.com/acme/infra" \
    "${HOME}/src/github.com/example/web" \
    "${HOME}/src/github.com/example/api"
) > "${ENHANCD_DIR}/enhancd.log"

# A custom option, -G, offering the repositories that a made-up ghq knows
mkdir -p "${HOME}/bin" "${HOME}/.config/enhancd"
cat > "${HOME}/bin/ghq" <<'GHQ'
#!/bin/sh
printf '%s\n' github.com/acme/dotfiles github.com/acme/infra \
  github.com/example/api github.com/example/cli github.com/example/web
GHQ
chmod +x "${HOME}/bin/ghq"
printf 'short:-G\tlong:--ghq\tdesc:Show ghq path\tfunc:ghq list\tcondition:which ghq\tformat:$HOME/src/%%\n' \
  > "${HOME}/.config/enhancd/config.ltsv"

if [ -n "${ZSH_VERSION-}" ]; then
  PROMPT='%F{blue}%~%f $ '
  # init.sh calls compdef; VHS starts zsh without compinit
  autoload -Uz compinit && compinit -u
else
  PS1='\[\e[34m\]\w\[\e[0m\] $ '
fi

source /enhancd/init.sh
builtin cd "${HOME}/src/github.com/example/api"
unset demo_dirs d
