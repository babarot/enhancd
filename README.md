<div align="center">

<img alt="enhancd" src="docs/logo/enhancd.svg" width="420">

A `cd` command that lets you pick where to go from the directories you have visited, with your interactive filter (fzf and the like).

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://gazo.dev/assets/7fa761b6-77f6-485a-b855-86389e15204b.gif">
  <source media="(prefers-color-scheme: light)" srcset="https://gazo.dev/assets/710b472e-cc5b-4685-94c3-33b894854e1e.gif">
  <img alt="cd with no argument lists the visited directories, a few letters narrow them down, and cd .. goes up to any parent" src="https://gazo.dev/assets/7fa761b6-77f6-485a-b855-86389e15204b.gif" width="720">
</picture>

</div>

## Features

- `cd` with no argument lists the directories you have visited, latest first, to pick one in the filter
- `cd <name>` finds visited directories by name, even when the name is misspelled a little
- `cd -` lists the directories visited latest, `cd ..` the parents of the current one, and `cd .` the ones under it
- Custom options add lists of your own, such as `cd -G` for the repositories of [ghq](https://github.com/x-motemen/ghq)
- Works on bash, zsh and fish
- Written in shell and awk only: nothing to build, and the filter is the only other thing to install

Everything else stays as the builtin `cd` does it: a directory that exists is entered at once, and `CDPATH` and the options of the builtin `cd` keep working.

## Requirements

- bash, zsh, or fish 3.0 or later
- awk: any POSIX awk. gawk, mawk and the awk of macOS are tested
- An interactive filter: [fzf](https://github.com/junegunn/fzf), [fzy](https://github.com/jhawthorn/fzy), [peco](https://github.com/peco/peco), [skim](https://github.com/lotabout/skim), [zf](https://github.com/natecraddock/zf) or any other command that reads lines and prints the one picked

Without a filter, `cd` works as the builtin `cd`.

## Installation

### bash and zsh

Clone the repository and source `init.sh` from your `.bashrc` or `.zshrc`:

```console
$ git clone https://github.com/babarot/enhancd ~/.enhancd-plugin
```

```bash
source ~/.enhancd-plugin/init.sh
```

### zsh plugin managers

Any plugin manager that loads `enhancd.plugin.zsh` (or `init.sh`) works, before or after `compinit`.

[oh-my-zsh](https://github.com/ohmyzsh/ohmyzsh):

```console
$ git clone https://github.com/babarot/enhancd $ZSH_CUSTOM/plugins/enhancd
```

```zsh
plugins+=(enhancd)
```

[zinit](https://github.com/zdharma-continuum/zinit):

```zsh
zinit light babarot/enhancd
```

[sheldon](https://github.com/rossmacarthur/sheldon):

```console
$ sheldon add enhancd --github babarot/enhancd
```

[antidote](https://github.com/mattmc3/antidote), in `.zsh_plugins.txt`:

```text
babarot/enhancd
```

[zplug](https://github.com/zplug/zplug):

```zsh
zplug "babarot/enhancd", use:init.sh
```

### fish

With [Fisher](https://github.com/jorgebucaran/fisher):

```console
$ fisher install babarot/enhancd
```

The settings are universal variables on fish, set when enhancd is installed. Change them with `set -Ux`, for example `set -Ux ENHANCD_FILTER fzf`.

### afx

With [afx](https://github.com/babarot/afx), which can install the filter too:

```yaml
github:
- name: babarot/enhancd
  description: A cd command with an interactive filter
  owner: babarot
  repo: enhancd
  plugin:
    env:
      ENHANCD_FILTER: fzf --height 40%:fzy
    sources:
    - init.sh
```

## Usage

```console
$ cd [OPTIONS] [-|..|.|<name>]
```

| Argument | What `cd` does |
|---|---|
| (none) | Lists `HOME` first, then the visited directories, latest first |
| `<dir>` that exists | Goes there, as the builtin `cd` does (`CDPATH` included) |
| `<name>` that does not exist | Lists the visited directories whose name is like `<name>` |
| `-` | Lists the directories visited latest (10 of them) |
| `..` | Lists the parents of the current directory |
| `.` | Lists the directories under the current one |

When only one directory is listed, `cd` goes there without the filter. When you cancel the filter, `cd` stays where it is. Two or more arguments are passed to the builtin `cd` as they are, such as `cd old new` on zsh.

### No argument

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://gazo.dev/assets/beeed5ce-dcd1-4467-ab57-763b9851a7fc.gif">
  <source media="(prefers-color-scheme: light)" srcset="https://gazo.dev/assets/9d805ebb-d765-46bb-a950-11d4e4023045.gif">
  <img alt="cd with no argument lists HOME, then the visited directories" src="https://gazo.dev/assets/beeed5ce-dcd1-4467-ab57-763b9851a7fc.gif" width="600">
</picture>

`HOME` is always at the top, so pressing Enter goes home as the builtin `cd` does.

### `<name>`

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://gazo.dev/assets/4b475602-0de6-46c1-8601-f82befbc011a.gif">
  <source media="(prefers-color-scheme: light)" srcset="https://gazo.dev/assets/ee392bf9-c071-4e48-a07d-8e803e7647ca.gif">
  <img alt="cd dotfles finds dotfiles, and cd docs lists the two docs directories" src="https://gazo.dev/assets/4b475602-0de6-46c1-8601-f82befbc011a.gif" width="600">
</picture>

When `<name>` is not a directory, `cd` looks for it in the visited directories, by their last part. It takes the first of these that finds any: the directories named `<name>`, those whose name starts with it (also after a `.`), those whose name contains it, and those whose name is close to it, so it may be misspelled a little. `<name>` is taken as it is, not as a pattern. With a `/` in it, as many last parts are compared: `cd src/enh` finds `~/src/enhancd`.

### `-`

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://gazo.dev/assets/90cb6115-278c-48c3-8ed4-48f0a0fd1ad7.gif">
  <source media="(prefers-color-scheme: light)" srcset="https://gazo.dev/assets/91fdd9b7-589e-4937-b8ef-98c8f7f05c74.gif">
  <img alt="cd - lists the directories visited latest" src="https://gazo.dev/assets/90cb6115-278c-48c3-8ed4-48f0a0fd1ad7.gif" width="600">
</picture>

Lists the `ENHANCD_HYPHEN_NUM` directories visited latest, without `HOME`.

### `..`

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://gazo.dev/assets/0394b3ad-54f7-4882-8ad7-77e4ad5106be.gif">
  <source media="(prefers-color-scheme: light)" srcset="https://gazo.dev/assets/ec167a0a-6fb7-4d7d-98ba-f5d23df3868e.gif">
  <img alt="cd .. lists every parent of the current directory" src="https://gazo.dev/assets/0394b3ad-54f7-4882-8ad7-77e4ad5106be.gif" width="600">
</picture>

Lists every parent of the current directory, nearest first, down to `/`. No more `cd ../../..`.

### `.`

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://gazo.dev/assets/3d5a92d6-52b8-4ced-b144-e6078598f818.gif">
  <source media="(prefers-color-scheme: light)" srcset="https://gazo.dev/assets/03af33b2-9d9a-45b2-8fd9-99f9a6f793a7.gif">
  <img alt="cd . lists the directories under the current one" src="https://gazo.dev/assets/3d5a92d6-52b8-4ced-b144-e6078598f818.gif" width="600">
</picture>

Lists the directories under the current one, at any depth. It uses [fd](https://github.com/sharkdp/fd) when it is installed, and `find` otherwise. With `find`, hidden directories are left out. With `fd`, hidden directories are listed, but `.git` and the directories ignored by `.gitignore` are left out.

### Piping

On zsh, paths piped to `cd` are listed in the filter:

```console
$ ls -d ~/src/github.com/*/* | cd
```

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://gazo.dev/assets/fb9190e9-4660-4911-ae9a-70e6d1799b90.gif">
  <source media="(prefers-color-scheme: light)" srcset="https://gazo.dev/assets/a05fca46-27d4-48a5-93da-fe165e37125b.gif">
  <img alt="paths piped to cd are listed in the filter" src="https://gazo.dev/assets/fb9190e9-4660-4911-ae9a-70e6d1799b90.gif" width="600">
</picture>

Piping works on zsh only. On bash, each command of a pipe runs in a subshell, where `cd` cannot change the directory of your shell.

### fish: Alt+F

On fish, <kbd>Alt</kbd>+<kbd>F</kbd> lets you pick a visited directory with the filter and puts it on the command line, for any command.

## Custom options

`cd -h` lists the options:

```console
$ cd -h
Usage: cd [OPTIONS] [dir]

OPTIONS:
  -h, --help          Show help message
  -L                  (default) retain symbolic links ignoring CHASE_LINKS
  -P                  (default) resolve symbolic links as CHASE_LINKS
  -G, --ghq           Show ghq path
```

The options of the builtin `cd` (`-L` and `-P` on bash and zsh, and `-q` and `-s` on zsh too) are passed to it. Other options come from `config.ltsv` files, so you can add your own. Each line is an option in [LTSV](http://ltsv.org) (labels and values, separated by tabs). This one makes `cd -G` list the repositories of ghq:

```tsv
short:-G	long:--ghq	desc:Show ghq path	func:ghq list	condition:which ghq	format:$HOME/src/%
```

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://gazo.dev/assets/670eabc5-7331-4331-9dec-d78c83da6329.gif">
  <source media="(prefers-color-scheme: light)" srcset="https://gazo.dev/assets/f218a1f9-6565-445c-baa5-8ad11bd066be.gif">
  <img alt="cd -G lists the repositories of ghq" src="https://gazo.dev/assets/670eabc5-7331-4331-9dec-d78c83da6329.gif" width="600">
</picture>

| Label | Description |
|---|---|
| `short` | The short option, such as `-G` |
| `long` | The long option, such as `--ghq` |
| `desc` | The description shown by `cd -h` |
| `func` | The command that prints the directories to list. Required |
| `condition` | A command that tells whether the option can be used now. The option is hidden when it fails |
| `format` | How to turn the line picked into a directory: `%` is replaced by the line. For commands that print relative paths, such as `ghq list` |

An option needs `func`, and `short` or `long` or both. `func` and `condition` are run with `$SHELL`. `format` is expanded by your shell, so you can use variables and a leading `~`; on fish, write `$HOME`, not `${HOME}`.

enhancd reads these files in order, and when an option is defined in more than one, the last one is used:

1. `functions/enhancd/config.ltsv` in enhancd
2. `$ENHANCD_DIR/config.ltsv`
3. `~/.config/enhancd/config.ltsv`

## Configuration

Set these as environment variables before enhancd is loaded (on fish, as universal variables with `set -Ux`).

| Variable | Default | Description |
|---|---|---|
| `ENHANCD_DIR` | `~/.enhancd` | Where the log and your `config.ltsv` are |
| `ENHANCD_FILTER` | `fzy:fzf:peco:sk:zf` | The filters to use, the first one installed wins |
| `ENHANCD_COMMAND` | `cd` | The name of the command enhancd defines |
| `ENHANCD_ENABLE_HOME` | `true` | List directories on `cd` with no argument |
| `ENHANCD_ENABLE_HYPHEN` | `true` | List directories on `cd -` |
| `ENHANCD_ENABLE_DOUBLE_DOT` | `true` | List directories on `cd ..` |
| `ENHANCD_ENABLE_SINGLE_DOT` | `true` | List directories on `cd .` |
| `ENHANCD_ARG_HOME` | (empty) | The argument that lists what `cd` with no argument would |
| `ENHANCD_ARG_HYPHEN` | `-` | The argument that lists what `cd -` would |
| `ENHANCD_ARG_DOUBLE_DOT` | `..` | The argument that lists what `cd ..` would |
| `ENHANCD_ARG_SINGLE_DOT` | `.` | The argument that lists what `cd .` would |
| `ENHANCD_HYPHEN_NUM` | `10` | How many directories `cd -` lists |
| `ENHANCD_USE_ABBREV` | `false` | Show `HOME` as `~` in the lists from the log |
| `ENHANCD_HOOK_AFTER_CD` | (empty) | A command to run after each `cd` |
| `ENHANCD_LOG_LIMIT` | `1000` | How many directories the log keeps |
| `ENHANCD_IGNORE` | (empty) | Directories not to record or list |
| `ENHANCD_FORGET` | (empty) | Directories to remove from the log once they are gone |

### `ENHANCD_FILTER`

A colon-separated list of commands, like `PATH`. A command may have arguments. enhancd uses the first one that is installed:

```bash
export ENHANCD_FILTER="fzf --height 40% --reverse:fzy"
```

### `ENHANCD_COMMAND`

To keep `cd` as it is and use enhancd under another name, set this before enhancd is loaded:

```bash
export ENHANCD_COMMAND=ecd
```

### `ENHANCD_ENABLE_*` and `ENHANCD_ARG_*`

With `ENHANCD_ENABLE_*` set to `false`, the argument does what the builtin `cd` does with it: `cd` goes to `HOME`, `cd -` to the previous directory (and fails when there is none), `cd ..` to the parent, and `cd .` stays.

`ENHANCD_ARG_*` moves the list to another argument, and leaves the original one to the builtin `cd`. For example, with `ENHANCD_ARG_DOUBLE_DOT=...`, `cd ...` lists the parents and `cd ..` goes to the parent. With `ENHANCD_ARG_HOME=@`, `cd @` lists the visited directories and `cd` goes to `HOME`.

On fish, which has no `OLDPWD`, the previous directory of `cd -` is the last one in `dirprev`, as on fish's own `cd`.

### `ENHANCD_USE_ABBREV`

With `true`, the lists from the log (`cd` with no argument, `cd <name>` and `cd -`) show `/home/you/src` as `~/src`. `cd ..` still shows full paths, and `cd .` relative ones.

### `ENHANCD_HOOK_AFTER_CD`

A command run after each `cd`, such as `ls`.

### `ENHANCD_LOG_LIMIT`

When the log grows past this many directories, the ones visited longest ago are dropped. The first time a log longer than the limit is cut, the original is kept as `enhancd.log.bak` in `ENHANCD_DIR`.

### `ENHANCD_IGNORE`

Colon-separated glob patterns of directories not to record in the log, nor to list from it. Use it for directories you do not go back to, such as temporary ones, which would otherwise fill the log. It also helps with slow places such as network drives: directories that are not listed are not checked for existence either, so `cd` does not wait on them.

A pattern is matched against the whole path: `*` matches any string, `/` included, and `?` any one character. `dir/*` matches `dir` itself as well.

```bash
export ENHANCD_IGNORE="/tmp/*:/private/tmp/*:$HOME/Downloads/*:/Volumes/nas/*"
```

```fish
# Quote the patterns, or fish expands them
set -Ux ENHANCD_IGNORE '/tmp/*' '/private/tmp/*' "$HOME/Downloads/*" '/Volumes/nas/*'
```

Directories already in the log are not removed when they start to match: they are no longer listed, and leave the log as it grows past `ENHANCD_LOG_LIMIT`. `HOME` is always recorded and listed, even when a pattern matches it.

### `ENHANCD_FORGET`

Colon-separated glob patterns, written as for `ENHANCD_IGNORE`, of directories to remove from the log once they no longer exist.

A directory that no longer exists is not listed, but stays in the log, since it may be on a volume that is unmounted for now. Directories that are made and removed all the time, such as git worktrees, would then stay in the log until `ENHANCD_LOG_LIMIT` pushes them out. Listed here, they are removed as soon as they are found missing:

```bash
export ENHANCD_FORGET="*/.claude/worktrees/*:*/.worktrees/*"
```

```fish
# Quote the patterns, or fish expands them
set -Ux ENHANCD_FORGET '*/.claude/worktrees/*' '*/.worktrees/*'
```

Unlike `ENHANCD_IGNORE`, these directories are recorded and listed while they exist. Missing ones are removed when you next go to a directory picked from the log (`cd` with no argument, `cd <name>` or `cd -`); cancelling the filter removes nothing.

## How it works

enhancd keeps the directories you visit in `$ENHANCD_DIR/enhancd.log`, one per line, the latest last. After each `cd`, the current directory moves to the end of the log.

The first time you visit a directory, enhancd also records the directories around it: its parent, the directories next to it and the ones right under it (hidden ones left out). So `cd <name>` can find them before you have visited them. They only fill the room the log has left under `ENHANCD_LOG_LIMIT`, so they never push out a directory you really visited.

Directories that no longer exist stay in the log but are not listed (see `ENHANCD_FORGET`). The log is updated by writing a new file and moving it over the old one, so a `cd` in another shell never reads half a log. If `enhancd.log` is a symbolic link, it is replaced by a regular file.

## Similar tools

These jump to a directory picked for you by how often and how recently you visited it. enhancd lists the candidates and lets you pick.

- [ajeetdsouza/zoxide](https://github.com/ajeetdsouza/zoxide)
- [rupa/z](https://github.com/rupa/z)
- [skywind3000/z.lua](https://github.com/skywind3000/z.lua)
- [wting/autojump](https://github.com/wting/autojump)
- [gsamokovarov/jump](https://github.com/gsamokovarov/jump)
- [changyuheng/zsh-interactive-cd](https://github.com/changyuheng/zsh-interactive-cd)
- [clvv/fasd](https://github.com/clvv/fasd) (archived)

## Development

The tasks are run with [mise](https://mise.jdx.dev):

```console
$ mise run test          # the tests on bash, zsh and fish (needs bats)
$ mise run test zsh      # on one shell
$ mise run coverage -v   # which statements of the awk core the tests run (needs gawk)
$ mise run demo          # record the GIFs of this README into docs/demo (needs Docker)
$ mise run logo          # build the animated logo into docs/logo (needs uv)
```

See [test/README.md](test/README.md) for how the tests work. The GIFs are recorded with [VHS](https://github.com/charmbracelet/vhs) from the tapes in [docs/tapes](docs/tapes). They are not committed, to keep the clone small: they are hosted on gazo.dev ([babarot/r2-image-hosting](https://github.com/babarot/r2-image-hosting)).

## Contributors

Thanks to everyone who has contributed to enhancd.

<a href="https://github.com/babarot/enhancd/graphs/contributors">
  <img alt="The contributors of enhancd" src="https://contrib.rocks/image?repo=babarot/enhancd">
</a>

## Star history

<a href="https://star-history.com/#babarot/enhancd&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=babarot/enhancd&type=Date&theme=dark">
    <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=babarot/enhancd&type=Date">
    <img alt="The stars of enhancd over time" src="https://api.star-history.com/svg?repos=babarot/enhancd&type=Date" width="600">
  </picture>
</a>

## License

[MIT](https://babarot.mit-license.org)
