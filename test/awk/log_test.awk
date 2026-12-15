# log_dirs and walk_dirs: reading the log, and the dirs found on the first
# visit to a dir. unit.bats makes the tree under T_TMP/w first.

BEGIN {
  logf = t_file("log", "/a\n/b\n\n/a\n/c\n/tmp/x\n")
  n = log_dirs(logf, d1)
  t_eq("log: newest first, each once", t_join(d1, n), "/tmp/x|/c|/a|/b")
  ENVIRON["ENHANCD_IGNORE"] = "/tmp/*"
  n = log_dirs(logf, d2)
  t_eq("log: ignored", t_join(d2, n), "/c|/a|/b")
  delete ENVIRON["ENHANCD_IGNORE"]
  t_eq("log: no file", log_dirs(ENVIRON["T_TMP"] "/none", d3), 0)

  w = ENVIRON["T_TMP"] "/w"
  n = walk_dirs(w "/p", d4)
  # find prints them in no fixed order
  for (i = 1; i <= n; i++) {
    d4[i] = substr(d4[i], length(w) + 1)
  }
  t_eq("walk: the dir, its sub dirs, its parent and siblings", t_sort_join(d4, n), "|/p|/p|/p/a|/p/b|/q'uote")

  # A dir right under / has / for its parent
  n = walk_dirs("/enhancd-test-none", d5)
  found = 0
  for (i = 1; i <= n; i++) {
    if (d5[i] == "/") {
      found = 1
    }
  }
  t_true("walk: the parent of a top dir is /", found)

  exit t_done()
}

function t_sort_join(arr, n,    i, j, x) {
  for (i = 2; i <= n; i++) {
    x = arr[i]
    for (j = i - 1; j >= 1 && arr[j] > x; j--) {
      arr[j + 1] = arr[j]
    }
    arr[j + 1] = x
  }
  return t_join(arr, n)
}
