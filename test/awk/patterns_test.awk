# glob_to_regex, compile_patterns and match_any: the globs of
# ENHANCD_IGNORE and ENHANCD_FORGET

BEGIN {
  t_eq("glob: star", glob_to_regex("*.go"), ".*[.]go")
  t_eq("glob: question", glob_to_regex("a?c"), "a.c")
  t_eq("glob: caret", glob_to_regex("a^b"), "a\\^b")
  t_eq("glob: backslash", glob_to_regex("a\\b"), "a\\\\b")
  t_eq("glob: space", glob_to_regex("a b"), "a[ ]b")
  t_eq("glob: parens", glob_to_regex("x(y)"), "x[(]y[)]")
  t_eq("glob: brackets", glob_to_regex("[a]"), "[[]a[]]")
  t_eq("glob: dollar and plus", glob_to_regex("$a+"), "[$]a[+]")
  t_eq("glob: non-ASCII", glob_to_regex("日本"), "日本")
  t_eq("glob: empty", glob_to_regex(""), "")

  t_eq("compile: empty", compile_patterns("", p0), 0)
  t_eq("compile: empty count", p0[0], 0)
  t_eq("compile: two", compile_patterns("/a/*:b?c", p1), 2)
  t_eq("compile: under", p1[1], "^/a(/.*)?$")
  t_eq("compile: exact", p1[2], "^b.c$")
  t_eq("compile: count", p1[0], 2)
  t_eq("compile: empty entries", compile_patterns("::/x::", p2), 1)
  t_eq("compile: empty entries skipped", p2[1], "^/x$")
  t_eq("compile: dot before /*", (compile_patterns("/a.b/*", p3) ? p3[1] : ""), "^/a[.]b(/.*)?$")

  compile_patterns("/tmp/*:*/node_modules:/x/日本*:/a.b:/l/[x]:/c^d:/e\\f", p)
  t_true("match: X/* matches X", match_any("/tmp", p))
  t_true("match: X/* matches under X", match_any("/tmp/a/b", p))
  t_false("match: X/* is not a prefix", match_any("/tmpx", p))
  t_true("match: leading star", match_any("/p/node_modules", p))
  t_false("match: anchored at the end", match_any("/p/node_modules/a", p))
  t_true("match: non-ASCII", match_any("/x/日本語", p))
  t_false("match: other non-ASCII", match_any("/x/語", p))
  t_true("match: dot itself", match_any("/a.b", p))
  t_false("match: dot is literal", match_any("/axb", p))
  t_true("match: brackets themselves", match_any("/l/[x]", p))
  t_false("match: brackets are literal", match_any("/l/x", p))
  t_true("match: caret", match_any("/c^d", p))
  t_true("match: backslash", match_any("/e\\f", p))
  t_false("match: nothing compiled", match_any("/tmp", p0))

  exit t_done()
}
