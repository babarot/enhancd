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
#   list <log>
#     Print the dirs of the log to check for existence: newest first, each
#     once, without those matching ENHANCD_IGNORE.
#
#   narrow <kind> <pwd> [query]
#     Read on stdin the output of list, an empty line, then the dirs of it
#     that exist. Print the candidates for the filter. kind is one of:
#       history  dirs matching query (all when it is empty)
#       home     HOME, then the dirs
#       mru      the dirs without HOME, at most ENHANCD_HYPHEN_NUM
#     The current dir is never a candidate. With ENHANCD_USE_ABBREV, HOME
#     is shown as ~.
#     When dirs matching ENHANCD_FORGET were checked and not found, an
#     empty line follows the candidates, then those dirs, to be given to
#     update.
#
#   parents <pwd>
#     Print the parent dirs of pwd, nearest first, ending with /.
#
#   update <log> <tmp> <pwd>
#     Write the new content of the log to <tmp> after a cd to <pwd>.
#     The caller moves <tmp> over <log> when this exits 0.
#     Dirs on stdin (from narrow) are removed from the log.
#
# Written for POSIX awk: it has to work on gawk, mawk and BSD awk.
#
# Paths and characters are compared with same(), not with ==. macOS awk
# compares strings by collation, and in a UTF-8 locale many characters
# collate equal ("/x/日本" == "/x/語" is true there).

BEGIN {
  mode = ARGV[1]
  if (mode == "list") {
    exit list(ARGV[2])
  }
  if (mode == "narrow") {
    exit narrow(ARGV[2], ARGV[3], ARGV[4])
  }
  if (mode == "parents") {
    exit parents(ARGV[2])
  }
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
function update(logfile, tmp, pwd,    home, limit, n, lines, line, i, first, walk, w, seq, s, seen, kept, k, bak, forget) {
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

  # Dirs to forget, from narrow
  while ((getline line < "/dev/stdin") > 0) {
    if (line != "") {
      forget[line] = 1
    }
  }

  n = 0
  while ((getline line < logfile) > 0) {
    if (!(line in forget)) {
      lines[++n] = line
    }
  }
  close(logfile)

  first = 1
  for (i = 1; i <= n; i++) {
    if (same(lines[i], pwd)) {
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
  if (!match_any(pwd, ignore) || same(pwd, home)) {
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

# list prints the log newest first, each dir once, without the dirs
# matching ENHANCD_IGNORE.
function list(logfile,    n, lines, line, i, seen, ignore) {
  compile_patterns(ENVIRON["ENHANCD_IGNORE"], ignore)
  n = 0
  while ((getline line < logfile) > 0) {
    lines[++n] = line
  }
  close(logfile)
  for (i = n; i >= 1; i--) {
    line = lines[i]
    if (line == "" || (line in seen)) {
      continue
    }
    seen[line] = 1
    if (!match_any(line, ignore)) {
      print line
    }
  }
  return 0
}

# narrow reads what list printed and which of it exists, and prints the
# candidates; see the comment at the top.
function narrow(kind, pwd, query,    home, line, n, checked, found, nfound, dirs, d, i, out, o, seen, limit, forget, nf) {
  if (kind != "history" && kind != "home" && kind != "mru") {
    print "enhancd: narrow: unknown kind: " kind > "/dev/stderr"
    return 2
  }
  home = ENVIRON["HOME"]

  n = 0
  while ((getline line < "/dev/stdin") > 0 && line != "") {
    checked[++n] = line
  }
  nfound = 0
  while ((getline line < "/dev/stdin") > 0) {
    if (line != "") {
      found[line] = 1
      nfound++
    }
  }

  # The dirs that exist, in the order of the log
  d = 0
  for (i = 1; i <= n; i++) {
    if (checked[i] in found) {
      dirs[++d] = checked[i]
    }
  }

  if (kind == "history" && query != "") {
    d = search(dirs, d, query)
  }

  o = 0
  if (kind == "home" && home != "") {
    out[++o] = home
    seen[home] = 1
  }
  limit = -1
  if (kind == "mru") {
    limit = ENVIRON["ENHANCD_HYPHEN_NUM"]
    limit = (limit ~ /^[0-9]+$/) ? limit + 0 : 10
  }
  for (i = 1; i <= d; i++) {
    if (same(dirs[i], pwd) || (dirs[i] in seen)) {
      continue
    }
    if (kind == "mru" && same(dirs[i], home)) {
      continue
    }
    if (limit >= 0 && o >= limit) {
      break
    }
    seen[dirs[i]] = 1
    out[++o] = dirs[i]
  }

  for (i = 1; i <= o; i++) {
    print abbrev(out[i], home)
  }

  # Forget only what was really checked and not found. When nothing was
  # found at all, the check itself most likely did not run.
  if (nfound > 0 && compile_patterns(ENVIRON["ENHANCD_FORGET"], forget) > 0) {
    nf = 0
    for (i = 1; i <= n; i++) {
      if (!(checked[i] in found) && !same(checked[i], home) && match_any(checked[i], forget)) {
        if (nf++ == 0) {
          print ""
        }
        print checked[i]
      }
    }
  }
  return 0
}

# abbrev shows HOME as ~ when ENHANCD_USE_ABBREV is true.
function abbrev(path, home) {
  if (ENVIRON["ENHANCD_USE_ABBREV"] != "true" || home == "" || same(home, "/")) {
    return path
  }
  if (same(path, home)) {
    return "~"
  }
  if (same(substr(path, 1, length(home) + 1), home "/")) {
    return "~" substr(path, length(home) + 1)
  }
  return path
}

# search keeps in dirs[1..n] the dirs whose last element matches query,
# and returns how many are left. A dir matches when its last element is
# similar enough to query (Levenshtein distance), or when it matches query
# as a regular expression. When any dir is similar, the dirs matching only
# as a regular expression are dropped.
function search(dirs, n, query,    re, i, base, sim, rx, ns, nr, s, r, k, cache) {
  re = "/.?" query "[^/]*$"
  ns = 0
  nr = 0
  for (i = 1; i <= n; i++) {
    base = dirs[i]
    sub(/.*\//, "", base)
    if (base in cache) {
      k = cache[base]
    } else {
      k = similar(base, query)
      cache[base] = k
    }
    if (k) {
      sim[++ns] = dirs[i]
    } else if (dirs[i] ~ re) {
      rx[++nr] = dirs[i]
    }
  }
  if (ns > 0) {
    for (i = 1; i <= ns; i++) {
      dirs[i] = sim[i]
    }
    return ns
  }
  for (i = 1; i <= nr; i++) {
    dirs[i] = rx[i]
  }
  return nr
}

# similar tells whether a and b are at least 70% similar:
# 1 - distance / (length(a) + length(b)) >= 0.7
function similar(a, b,    la, lb, max, d) {
  la = length(a)
  lb = length(b)
  # The largest distance that can pass, with a margin for the rounding
  # of the check below
  max = int(0.3 * (la + lb)) + 1
  if (la - lb > max || lb - la > max) {
    return 0
  }
  # The distance is at least the number of characters of the longer one
  # that the other does not have: a cheap check that rules out most
  if (bag_distance(a, b, la, lb) > max) {
    return 0
  }
  d = distance(a, b, la, lb, max)
  return (1 - d / (la + lb)) * 100 >= 70
}

# bag_distance returns how many characters of the longer of a and b are
# not matched by a character of the other, ignoring their order. It is
# never more than the Levenshtein distance.
function bag_distance(a, b, la, lb,    count, i, c, common) {
  split("", count)
  for (i = 1; i <= la; i++) {
    count[substr(a, i, 1)]++
  }
  common = 0
  for (i = 1; i <= lb; i++) {
    c = substr(b, i, 1)
    if (count[c] > 0) {
      count[c]--
      common++
    }
  }
  return (la > lb ? la : lb) - common
}

# distance returns the Levenshtein distance between a and b, or max + 1
# once it is known to be more than max.
function distance(a, b, la, lb, max,    prev, cur, i, j, c, v, lo, x) {
  if (la == 0) {
    return lb
  }
  if (lb == 0) {
    return la
  }
  for (j = 0; j <= lb; j++) {
    prev[j] = j
  }
  for (i = 1; i <= la; i++) {
    c = substr(a, i, 1)
    cur[0] = i
    lo = i
    for (j = 1; j <= lb; j++) {
      v = prev[j - 1] + (same(c, substr(b, j, 1)) ? 0 : 1)
      x = prev[j] + 1
      if (x < v) {
        v = x
      }
      x = cur[j - 1] + 1
      if (x < v) {
        v = x
      }
      cur[j] = v
      if (v < lo) {
        lo = v
      }
    }
    if (lo > max) {
      return max + 1
    }
    for (j = 0; j <= lb; j++) {
      prev[j] = cur[j]
    }
  }
  return prev[lb]
}

# parents prints the parent dirs of pwd, nearest first, ending with /.
# One per slash in pwd, so / itself prints /, and a path that is not
# absolute cannot loop.
function parents(pwd,    d, n, i) {
  d = pwd
  n = gsub(/\//, "/", d)
  for (i = 0; i < n; i++) {
    sub(/\/[^\/]*$/, "", d)
    print (length(d) == 0 ? "/" : d)
  }
  return 0
}

# walk_dirs stores in dirs the sub dirs of pwd and of its parent (that is,
# its siblings), with the two dirs themselves, skipping hidden ones.
# Returns how many were stored.
function walk_dirs(pwd, dirs,    parent, cmd, line, w) {
  parent = pwd
  sub(/\/[^\/]*$/, "", parent)
  if (length(parent) == 0) {
    parent = "/"
  }
  cmd = "find " shquote(pwd)
  if (!same(parent, pwd)) {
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
function compile_patterns(spec, pats,    globs, n, i, m, g) {
  n = split(spec, globs, ":")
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

# same tells whether a and b are the same string, byte for byte
function same(a, b) {
  return length(a) == length(b) && (length(a) == 0 || index(a, b) == 1)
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
