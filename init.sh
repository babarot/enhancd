#!/bin/bash
# vim: ft=zsh

export ENHANCD_ROOT
export ENHANCD_COMMAND
export ENHANCD_FILTER
export ENHANCD_DIR="${ENHANCD_DIR:-$HOME/.enhancd}"
export ENHANCD_ENABLE_DOUBLE_DOT="${ENHANCD_ENABLE_DOUBLE_DOT:-true}"
export ENHANCD_ENABLE_SINGLE_DOT=${ENHANCD_ENABLE_SINGLE_DOT:-true}
export ENHANCD_ENABLE_HYPHEN="${ENHANCD_ENABLE_HYPHEN:-true}"
export ENHANCD_ENABLE_HOME="${ENHANCD_ENABLE_HOME:-true}"
export ENHANCD_ARG_DOUBLE_DOT="${ENHANCD_ARG_DOUBLE_DOT:-..}"
export ENHANCD_ARG_SINGLE_DOT="${ENHANCD_ARG_SINGLE_DOT:-.}"
export ENHANCD_ARG_HYPHEN="${ENHANCD_ARG_HYPHEN:--}"
export ENHANCD_ARG_HOME="${ENHANCD_ARG_HOME:-}"
export ENHANCD_HYPHEN_NUM="${ENHANCD_HYPHEN_NUM:-10}"
export ENHANCD_USE_ABBREV="${ENHANCD_USE_ABBREV:-false}"
export ENHANCD_LOG_LIMIT
export ENHANCD_IGNORE
export ENHANCD_FORGET

if [[ -n ${BASH_VERSION} ]]; then
  # BASH
  ENHANCD_ROOT="$(builtin cd "$(command dirname "${BASH_SOURCE}")" && pwd)"
elif [[ -n ${ZSH_VERSION} ]]; then
  # ZSH
  # The Zsh Plugin Standard's $0 handling: a plugin manager that copies
  # plugins elsewhere passes the original path in ZERO
  0="${ZERO:-${${0:#$ZSH_ARGZERO}:-${(%):-%N}}}"
  0="${${(M)0:#/*}:-$PWD/$0}"
  ENHANCD_ROOT="${0:A:h}"
  # Complete __enhancd::cd, which cd is an alias of, as cd. compdef exists
  # only after compinit, and many users run compinit after loading plugins:
  # then wait for the first prompt, when .zshrc has finished.
  if (( ${+functions[compdef]} )); then
    compdef _cd __enhancd::cd
  else
    __enhancd::compdef()
    {
      add-zsh-hook -d precmd __enhancd::compdef
      unfunction __enhancd::compdef
      if (( ${+functions[compdef]} )); then
        compdef _cd __enhancd::cd
      fi
    }
    autoload -Uz add-zsh-hook
    add-zsh-hook precmd __enhancd::compdef
  fi
fi

export _ENHANCD_VERSION="$(command cat "${ENHANCD_ROOT}/VERSION" 2>/dev/null)"

# core files
for src in ${ENHANCD_ROOT}/src/*.sh
do
  source "${src}"
done

# make a log file and a root directory
if [[ ! -d ${ENHANCD_DIR} ]]; then
  mkdir -p "${ENHANCD_DIR}"
fi
if [[ ! -f ${ENHANCD_DIR}/enhancd.log ]]; then
  touch "${ENHANCD_DIR}/enhancd.log"
fi

# alias to cd
eval "alias ${ENHANCD_COMMAND:=cd}=__enhancd::cd"

# Set the filter if empty
if [[ -z ${ENHANCD_FILTER} ]]; then
  ENHANCD_FILTER="fzy:fzf:peco:sk:zf"
fi
