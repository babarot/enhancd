# VHS with what the demos of enhancd need: zsh for the piping demo, and fzf
# as the filter. fd is left out on purpose: cd . would list with it, in an
# order that changes from run to run.
FROM ghcr.io/charmbracelet/vhs:v0.12.1
RUN apt-get update -qq \
  && apt-get install -y -qq --no-install-recommends zsh fzf > /dev/null \
  && rm -rf /var/lib/apt/lists/*
