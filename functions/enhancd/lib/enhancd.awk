# The core of enhancd, shared by bash, zsh and fish.
#
#   awk -f enhancd.awk -- <mode> [args...]
#
# It runs in BEGIN only and always exits there, so awk never opens the
# arguments as input files and never waits on the terminal. Arguments come
# through ARGV, not -v, since -v would interpret backslashes in paths.
# Settings come from the environment (ENVIRON).
#
# Modes:
#   update <log> <tmp> <pwd>
#     Write the new content of the log to <tmp> after a cd to <pwd>.
#     The caller moves <tmp> over <log> when this exits 0.
#
# Written for POSIX awk: it has to work on gawk, mawk and BSD awk.

BEGIN {
  mode = ARGV[1]
  if (mode == "update") {
    exit update(ARGV[2], ARGV[3], ARGV[4])
  }
  print "enhancd: unknown mode: " mode > "/dev/stderr"
  exit 2
}

# update builds the log after a cd to pwd, oldest first:
#
#   1. dirs found by the walk (only on the first visit to pwd)
#   2. the current log
#   3. HOME
#   4. pwd
#
# A dir that appears more than once keeps its last position. Then the
# oldest entries are dropped down to ENHANCD_LOG_LIMIT. Since the walk comes
# first, it only fills room the log has left, and never pushes out a dir
# that was really visited.
function update(logfile, tmp, pwd,    home, limit, n, lines, line, i, first, walk, w, seq, s, seen, kept, k, bak) {
  if (logfile == "" || tmp == "" || pwd == "") {
    print "enhancd: update: too few arguments" > "/dev/stderr"
    return 2
  }
  home = ENVIRON["HOME"]
  limit = ENVIRON["ENHANCD_LOG_LIMIT"]
  if (limit !~ /^[0-9]+$/ || limit + 0 < 1) {
    limit = 1000
  }
  limit = limit + 0
  compile_patterns(ENVIRON["ENHANCD_IGNORE"], ignore)

  n = 0
  while ((getline line < logfile) > 0) {
    lines[++n] = line
  }
  close(logfile)

  first = 1
  for (i = 1; i <= n; i++) {
    if (lines[i] == pwd) {
      first = 0
      break
    }
  }

  w = 0
  if (first && !match_any(pwd, ignore)) {
    w = walk_dirs(pwd, walk)
  }

  # seq: everything in the order described above
  s = 0
  for (i = 1; i <= w; i++) {
    if (!match_any(walk[i], ignore)) {
      seq[++s] = walk[i]
    }
  }
  for (i = 1; i <= n; i++) {
    seq[++s] = lines[i]
  }
  if (home != "") {
    seq[++s] = home
  }
  if (!match_any(pwd, ignore) || pwd == home) {
    seq[++s] = pwd
  }

  # kept: newest first, each dir once, at most limit entries
  k = 0
  for (i = s; i >= 1 && k < limit; i--) {
    if (seq[i] == "" || (seq[i] in seen)) {
      continue
    }
    seen[seq[i]] = 1
    kept[++k] = seq[i]
  }
  if (k == 0) {
    return 1
  }

  # The first time an oversized log is cut, keep the original: the entries
  # dropped here cannot be brought back.
  if (n > limit) {
    bak = logfile ".bak"
    if ((getline line < bak) < 0) {
      for (i = 1; i <= n; i++) {
        print lines[i] > bak
      }
      close(bak)
    } else {
      close(bak)
    }
  }

  for (i = k; i >= 1; i--) {
    print kept[i] > tmp
  }
  close(tmp)
  return 0
}

# walk_dirs stores in dirs the sub dirs of pwd and of its parent (that is,
# its siblings), with the two dirs themselves, skipping hidden ones.
# Returns how many were stored.
function walk_dirs(pwd, dirs,    parent, cmd, line, w) {
  parent = pwd
  sub(/\/[^\/]*$/, "", parent)
  if (parent == "") {
    parent = "/"
  }
  cmd = "find " shquote(pwd)
  if (parent != pwd) {
    cmd = cmd " " shquote(parent)
  }
  cmd = cmd " -maxdepth 1 -type d -name '.*' -prune -o -type d -print 2>/dev/null"
  w = 0
  while ((cmd | getline line) > 0) {
    dirs[++w] = line
  }
  close(cmd)
  return w
}

# compile_patterns turns a colon-separated list of globs into anchored
# regular expressions, stored in pats[1..n]. Returns n.
#
#   *  any string, including "/"
#   ?  any one character
#
# Every other character matches itself. "X/*" also matches X itself.
function compile_patterns(list, pats,    globs, n, i, m, g) {
  n = split(list, globs, ":")
  m = 0
  for (i = 1; i <= n; i++) {
    g = globs[i]
    if (g == "") {
      continue
    }
    if (g ~ /\/\*$/) {
      pats[++m] = "^" glob_to_regex(substr(g, 1, length(g) - 2)) "(/.*)?$"
    } else {
      pats[++m] = "^" glob_to_regex(g) "$"
    }
  }
  pats[0] = m
  return m
}

# glob_to_regex makes every character literal except * and ?. ASCII
# punctuation is put in a bracket ([.]), since how a backslash escape is read
# differs between awks; ^ and \ cannot be put in a bracket portably, so they
# are escaped. Other characters are left as they are: BSD awk reads a
# string byte by byte, and one byte of a multibyte character alone in a
# bracket makes its regex compiler fail.
function glob_to_regex(g,    re, i, c) {
  re = ""
  for (i = 1; i <= length(g); i++) {
    c = substr(g, i, 1)
    if (c == "*") {
      re = re ".*"
    } else if (c == "?") {
      re = re "."
    } else if (c == "^" || c == "\\") {
      re = re "\\" c
    } else if (index(" !\"#$%&'()+,.:;<=>@[]`{|}~", c) > 0) {
      re = re "[" c "]"
    } else {
      re = re c
    }
  }
  return re
}

function match_any(s, pats,    i) {
  for (i = 1; i <= pats[0]; i++) {
    if (s ~ pats[i]) {
      return 1
    }
  }
  return 0
}

# shquote quotes s for /bin/sh with single quotes.
function shquote(s,    out, i) {
  out = ""
  while ((i = index(s, "'")) > 0) {
    out = out substr(s, 1, i - 1) "'\\''"
    s = substr(s, i + 1)
  }
  return "'" out s "'"
}
