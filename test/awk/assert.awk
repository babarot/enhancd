# Helpers for the unit tests of enhancd.awk.
#
# A test file is run together with this file and the core, in this order:
#
#   awk -f test/awk/assert.awk -f test/awk/<name>_test.awk \
#       -f functions/enhancd/lib/enhancd.awk
#
# awk reads the files as one program, so the test can call any function of
# the core. Its BEGIN runs before the BEGIN of the core, and ends with
# `exit t_done()`, so the core never reads its arguments as a mode.
#
# Each awk has only global names besides the parameters of a function, so
# the helpers start with t_ and their state with T_, which the core never
# uses. Settings are given through ENVIRON, which the core reads: assign to
# it in the test, and delete the entry after.
#
# T_TMP (from the environment) is a directory the test may write to.

# t_eq passes when got and want are the same string, byte for byte. == is
# not used: macOS awk compares strings by collation, so in a UTF-8 locale
# many different characters are equal for it.
function t_eq(name, got, want) {
  T_RUN++
  if (length(got) == length(want) && (length(got) == 0 || index(got, want) == 1)) {
    return 1
  }
  T_FAILED++
  printf "not ok: %s\n  got:  [%s]\n  want: [%s]\n", name, got, want
  return 0
}

# t_true and t_false check the truth of a condition.
function t_true(name, cond) {
  return t_eq(name, cond ? "true" : "false", "true")
}

function t_false(name, cond) {
  return t_eq(name, cond ? "true" : "false", "false")
}

# t_join joins arr[1..n] with "|", to compare a list in one t_eq.
function t_join(arr, n,    s, i) {
  s = ""
  for (i = 1; i <= n; i++) {
    s = s (i > 1 ? "|" : "") arr[i]
  }
  return s
}

# t_file writes text to a new file under T_TMP, and returns its path.
function t_file(name, text,    path) {
  path = ENVIRON["T_TMP"] "/" name
  printf "%s", text > path
  close(path)
  return path
}

# t_done reports the result; exit with what it returns.
function t_done() {
  if (T_RUN == 0) {
    print "no assertion ran"
    return 1
  }
  if (T_FAILED > 0) {
    printf "%d of %d assertions failed\n", T_FAILED, T_RUN
    return 1
  }
  return 0
}
