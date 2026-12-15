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
#   narrow <kind> <pwd> <log> [query]
#     Read on stdin the dirs of list <log> that exist (the caller checks
#     them), and print the candidates for the filter. The list itself is
#     read here again from the log, so it never has to pass through the
#     shell, which is slow to hold a long one. kind is one of:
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
#   args <shell> <pwd> <oldpwd> <config> <config> <config> [<arg> <dir>]...
#     Tell what cd does with its arguments, in shell (bash, zsh or fish).
#     Each argument comes with the dir it names, as found by the shell
#     (itself, or through CDPATH), or an empty string when it names none.
#     Options come from the options of the shell's builtin cd and from the
#     config.ltsv files (later files override earlier ones). Prints the
#     action, then the flags for the builtin cd on one line (separated by
#     spaces), then what the action needs:
#       cd       the dirs to give the builtin cd, one per line
#       pick     the kind and the query for narrow
#       pick-raw the candidates for the filter, as they are
#       current  nothing; the candidates are the dirs under the current dir
#       run      the func and the format of a custom option
#       print    the text to print (the usage)
#       error    the message
#
#   update <log> <tmp> <pwd>
#     Write the new content of the log to <tmp> after a cd to <pwd>.
#     The caller moves <tmp> over <log> when this exits 0.
#     Dirs on stdin (from narrow) are removed from the log.
#
# Written for POSIX awk: it has to work on gawk, mawk, BSD awk and BusyBox
# awk.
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
    exit narrow(ARGV[2], ARGV[3], ARGV[4], ARGV[5])
  }
  if (mode == "parents") {
    exit parents(ARGV[2])
  }
  if (mode == "args") {
    exit args(ARGV[2], ARGV[3], ARGV[4])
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
function update(logfile, tmp, pwd,    home, limit, n, lines, line, i, first, walk, w, seq, s, seen, kept, k, bak, forget, ignore) {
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
function list(logfile,    dirs, n, i) {
  n = log_dirs(logfile, dirs)
  for (i = 1; i <= n; i++) {
    print dirs[i]
  }
  return 0
}

# log_dirs stores in dirs what list prints, and returns how many.
function log_dirs(logfile, dirs,    n, lines, line, i, seen, ignore, d) {
  compile_patterns(ENVIRON["ENHANCD_IGNORE"], ignore)
  n = 0
  while ((getline line < logfile) > 0) {
    lines[++n] = line
  }
  close(logfile)
  d = 0
  for (i = n; i >= 1; i--) {
    line = lines[i]
    if (line == "" || (line in seen)) {
      continue
    }
    seen[line] = 1
    if (!match_any(line, ignore)) {
      dirs[++d] = line
    }
  }
  return d
}

# narrow reads which dirs of list exist, and prints the candidates; see the
# comment at the top.
function narrow(kind, pwd, logfile, query,    home, line, n, checked, found, nfound, dirs, d, i, out, o, seen, limit, forget, nf) {
  if (kind != "history" && kind != "home" && kind != "mru") {
    print "enhancd: narrow: unknown kind: " kind > "/dev/stderr"
    return 2
  }
  home = ENVIRON["HOME"]

  n = log_dirs(logfile, checked)
  nfound = 0
  while ((getline line < "/dev/stdin") > 0) {
    if (line != "") {
      found[line] = 1
      nfound++
    }
  }

  # The dirs that exist, in the order of the log, without the current dir:
  # it is never a candidate, and left for search it could be the only match
  d = 0
  for (i = 1; i <= n; i++) {
    if ((checked[i] in found) && !same(checked[i], pwd)) {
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
    if (dirs[i] in seen) {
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

# search keeps in dirs[1..n] the dirs whose last element matches query, in
# their order, and returns how many are left. It takes the first of these
# that keeps any dir:
#
#   1. the last element is query
#   2. it starts with query, also after a "." (a hidden dir)
#   3. it contains query
#   4. it is similar to query, to forgive a typo
#
# So a dir named as typed is never pushed out by one with a similar name.
# query is taken as it is, never as a regular expression. When it has a /,
# as many last elements of the dir are compared: src/enh finds
# .../src/enhancd.
function search(dirs, n, query,    q, k, i, p, base, rank, best, out, o, cache) {
  q = query
  k = gsub(/\//, "", q) + 1
  best = 0
  for (i = 1; i <= n; i++) {
    base[i] = last_elements(dirs[i], k)
    p = index(base[i], query)
    if (same(base[i], query)) {
      rank[i] = 1
    } else if (p == 1 || (p == 2 && substr(base[i], 1, 1) == ".")) {
      rank[i] = 2
    } else if (p > 0) {
      rank[i] = 3
    } else {
      rank[i] = 0
    }
    if (rank[i] > 0 && (best == 0 || rank[i] < best)) {
      best = rank[i]
    }
  }
  # Only when nothing matches as it is: the Levenshtein distance is far
  # slower than index
  if (best == 0) {
    for (i = 1; i <= n; i++) {
      if (!(base[i] in cache)) {
        cache[base[i]] = similar(base[i], query)
      }
      if (cache[base[i]]) {
        rank[i] = 4
        best = 4
      }
    }
  }
  o = 0
  for (i = 1; i <= n; i++) {
    if (best > 0 && rank[i] == best) {
      out[++o] = dirs[i]
    }
  }
  for (i = 1; i <= o; i++) {
    dirs[i] = out[i]
  }
  return o
}

# last_elements returns the last k elements of path, joined with /
function last_elements(path, k,    s, out, i) {
  s = path
  out = ""
  for (i = 1; i <= k; i++) {
    if (!match(s, /\/[^\/]*$/)) {
      return i == 1 ? s : s "/" out
    }
    out = (i == 1) ? substr(s, RSTART + 1) : substr(s, RSTART + 1) "/" out
    s = substr(s, 1, RSTART - 1)
  }
  return out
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

# builtin_flags stores in flags the options of the builtin cd of shell,
# with their descriptions, in the order to list them. Returns how many.
function builtin_flags(shell, flags, desc,    n) {
  n = 0
  if (shell == "zsh") {
    flags[++n] = "-q"; desc[n] = "(default) quiet, no output or use of hooks"
    flags[++n] = "-s"; desc[n] = "(default) refuse to use paths with symlinks"
  }
  if (shell == "bash" || shell == "zsh") {
    flags[++n] = "-L"; desc[n] = "(default) retain symbolic links ignoring CHASE_LINKS"
    flags[++n] = "-P"; desc[n] = "(default) resolve symbolic links as CHASE_LINKS"
  }
  return n
}

# is_builtin_flag tells whether opt is an option of the builtin cd of shell
function is_builtin_flag(shell, opt,    flags, desc, n, i) {
  n = builtin_flags(shell, flags, desc)
  for (i = 1; i <= n; i++) {
    if (same(flags[i], opt)) {
      return 1
    }
  }
  # Accepted by bash, not listed
  return shell == "bash" && (same(opt, "-e") || same(opt, "-@"))
}

# read_options reads the options in the config.ltsv files named by
# ARGV[first] to ARGV[last], in order, into opts: opts[i, label] for each
# label of the i-th option. A file that cannot be read is skipped. Returns
# how many options there are.
function read_options(first, last, opts,    i, f, line, n, nf, fields, j, k) {
  n = 0
  for (i = first; i <= last; i++) {
    f = ARGV[i]
    while ((getline line < f) > 0) {
      if (line ~ /^(#|\/\/)/ || line ~ /^[ \t]*$/) {
        continue
      }
      n++
      nf = split(line, fields, "\t")
      for (j = 1; j <= nf; j++) {
        k = index(fields[j], ":")
        if (k > 0) {
          opts[n, substr(fields[j], 1, k - 1)] = substr(fields[j], k + 1)
        }
      }
    }
    close(f)
  }
  return n
}

# condition_ok tells whether the condition of an option holds: it is run
# with $SHELL, as the func is, with no output.
function condition_ok(cond,    sh) {
  if (cond == "") {
    return 1
  }
  sh = ENVIRON["SHELL"]
  if (sh == "") {
    sh = "sh"
  }
  return system(shquote(sh) " -c " shquote(cond) " </dev/null >/dev/null 2>&1") == 0
}

# lookup finds what to do with the option opt, from the options of the
# builtin cd and those in the config.ltsv files ARGV[first] to ARGV[last].
# Sets res["action"] to flag, run or error, and res["command"] and
# res["format"] for run, res["message"] for error.
function lookup(shell, opt, first, last, res,    opts, n, i, found, cond) {
  delete res
  if (is_builtin_flag(shell, opt)) {
    res["action"] = "flag"
    return
  }
  n = read_options(first, last, opts)
  found = 0
  for (i = 1; i <= n; i++) {
    if (same(opts[i, "short"], opt) || same(opts[i, "long"], opt)) {
      found = i
    }
  }
  res["action"] = "error"
  if (!found) {
    res["message"] = opt ": no such option"
    return
  }
  cond = opts[found, "condition"]
  res["command"] = opts[found, "func"]
  res["format"] = opts[found, "format"]
  if (!condition_ok(cond)) {
    res["message"] = opt ": does not meet '" cond "'"
    return
  }
  if (res["command"] == "") {
    res["message"] = opt ": 'func' label is required"
    return
  }
  if (res["format"] != "" && index(res["format"], "%") == 0) {
    res["message"] = opt ": 'format' label needs to include '%' (selected line)"
    return
  }
  res["action"] = "run"
}

# help prints the usage, with the options that can be used now, from the
# config.ltsv files ARGV[first] to ARGV[last]
function help(shell, first, last,    opts, n, i, flags, desc, nflags, listed) {
  print "Usage: cd [OPTIONS] [dir]"
  print ""
  print "OPTIONS:"
  n = read_options(first, last, opts)
  listed = 0
  # -h and --help first, then the options of the builtin cd, then the rest
  for (i = 1; i <= n; i++) {
    if (same(opts[i, "short"], "-h") && condition_ok(opts[i, "condition"])) {
      listed += help_line(opts[i, "short"], opts[i, "long"], opts[i, "desc"])
    }
  }
  nflags = builtin_flags(shell, flags, desc)
  for (i = 1; i <= nflags; i++) {
    listed += help_line(flags[i], "", desc[i])
  }
  for (i = 1; i <= n; i++) {
    if (!same(opts[i, "short"], "-h") && condition_ok(opts[i, "condition"])) {
      listed += help_line(opts[i, "short"], opts[i, "long"], opts[i, "desc"])
    }
  }
  if (listed == 0) {
    print "  No available options now"
  }
  print ""
  printf "Version: %s\n", ENVIRON["_ENHANCD_VERSION"]
  return 0
}

function help_line(short, long, desc) {
  if (short == "") {
    printf "  %s  %-15s %s\n", "  ", long, desc
  } else if (long == "") {
    printf "  %s  %-15s %s\n", short, "", desc
  } else {
    printf "  %s, %-15s %s\n", short, long, desc
  }
  return 1
}

# args tells what cd does with its arguments; see the comment at the top.
# The config.ltsv files are ARGV[5] to ARGV[7], and the arguments, each
# followed by the dir it names, start at ARGV[8].
function args(shell, pwd, oldpwd,    flags, i, a, n, plain, dir, res, rest) {
  flags = ""
  n = 0
  rest = 0
  for (i = 8; i < ARGC; i += 2) {
    a = ARGV[i]
    if (rest) {
      plain[++n] = a
      dir[n] = ARGV[i + 1]
      continue
    }
    if (same(a, "-h") || same(a, "--help")) {
      print "print"
      print ""
      return help(shell, 5, 7)
    }
    if (is_arg("HYPHEN", a)) {
      if (enabled("HYPHEN")) {
        return act_pick(flags, "mru", "")
      }
      return act_back(flags, oldpwd)
    }
    if (same(a, "-")) {
      return act_back(flags, oldpwd)
    }
    if (is_arg("DOUBLE_DOT", a)) {
      if (enabled("DOUBLE_DOT")) {
        print "pick-raw"
        print flags
        return parents(pwd)
      }
      return act_cd(flags, "..")
    }
    if (same(a, "..")) {
      return act_cd(flags, "..")
    }
    if (is_arg("SINGLE_DOT", a)) {
      if (enabled("SINGLE_DOT")) {
        print "current"
        print flags
        return 0
      }
      return act_cd(flags, ".")
    }
    if (same(a, ".")) {
      return act_cd(flags, ".")
    }
    if (is_arg("HOME", a)) {
      return act_home(flags)
    }
    if (same(a, "--")) {
      flags = add_flag(flags, a)
      rest = 1
      continue
    }
    if (substr(a, 1, 1) == "-") {
      lookup(shell, a, 5, 7, res)
      if (res["action"] == "flag") {
        flags = add_flag(flags, a)
        continue
      }
      if (res["action"] == "run") {
        print "run"
        print flags
        print res["command"]
        print res["format"]
        return 0
      }
      print "error"
      print ""
      print res["message"]
      return 0
    }
    plain[++n] = a
    dir[n] = ARGV[i + 1]
  }
  # With ENHANCD_ARG_HOME set, that argument offers the list, and cd with
  # no argument goes HOME as the builtin cd does
  if (n == 0 && ENVIRON["ENHANCD_ARG_HOME"] != "") {
    return act_cd(flags, ENVIRON["HOME"])
  }
  if (n == 0) {
    return act_home(flags)
  }
  if (n == 1 && dir[1] != "") {
    return act_cd(flags, dir[1])
  }
  if (n == 1) {
    return act_pick(flags, "history", plain[1])
  }
  # More than one: as the builtin cd takes them (zsh replaces a part of
  # the current dir, bash refuses)
  print "cd"
  print flags
  for (i = 1; i <= n; i++) {
    print plain[i]
  }
  return 0
}

# is_arg tells whether a is the argument set by ENHANCD_ARG_<name>
function is_arg(name, a,    v) {
  v = ENVIRON["ENHANCD_ARG_" name]
  return v != "" && same(a, v)
}

# enabled tells whether ENHANCD_ENABLE_<name> is not false
function enabled(name) {
  return ENVIRON["ENHANCD_ENABLE_" name] != "false"
}

function add_flag(flags, f) {
  return flags == "" ? f : flags " " f
}

function act_cd(flags, d) {
  print "cd"
  print flags
  print d
  return 0
}

# act_back goes to the previous dir, which the shell may not know yet
function act_back(flags, oldpwd) {
  if (oldpwd == "") {
    print "error"
    print ""
    print "cd: OLDPWD not set"
    return 0
  }
  return act_cd(flags, oldpwd)
}

function act_home(flags) {
  if (enabled("HOME")) {
    return act_pick(flags, "home", "")
  }
  return act_cd(flags, ENVIRON["HOME"])
}

function act_pick(flags, kind, query) {
  print "pick"
  print flags
  print kind
  print query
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
