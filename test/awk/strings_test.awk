# same, shquote, abbrev and the helpers that read the settings

BEGIN {
  t_true("same: equal", same("/a/b", "/a/b"))
  t_true("same: both empty", same("", ""))
  t_false("same: one empty", same("/a", ""))
  t_false("same: other empty", same("", "/a"))
  t_false("same: prefix", same("/a", "/a/b"))
  t_false("same: longer", same("aa", "a"))
  t_false("same: same length", same("abc", "abd"))
  # macOS awk says == for these in a UTF-8 locale
  t_false("same: non-ASCII", same("/x/日本", "/x/語"))
  t_true("same: non-ASCII equal", same("/x/日本", "/x/日本"))

  t_eq("shquote: empty", shquote(""), "''")
  t_eq("shquote: space", shquote("a b"), "'a b'")
  t_eq("shquote: quote", shquote("it's"), "'it'\\''s'")
  t_eq("shquote: only quotes", shquote("''"), "'" "'\\''" "'\\''" "'")
  t_eq("shquote: dollar", shquote("$HOME `x`"), "'$HOME `x`'")

  t_eq("add_flag: first", add_flag("", "-P"), "-P")
  t_eq("add_flag: next", add_flag("-P", "--"), "-P --")

  t_eq("abbrev: off", abbrev("/h/u/src", "/h/u"), "/h/u/src")
  ENVIRON["ENHANCD_USE_ABBREV"] = "true"
  t_eq("abbrev: home", abbrev("/h/u", "/h/u"), "~")
  t_eq("abbrev: under home", abbrev("/h/u/src", "/h/u"), "~/src")
  t_eq("abbrev: non-ASCII", abbrev("/h/u/日本", "/h/u"), "~/日本")
  t_eq("abbrev: home is a prefix of the name", abbrev("/h/user", "/h/u"), "/h/user")
  t_eq("abbrev: outside home", abbrev("/opt/u", "/h/u"), "/opt/u")
  t_eq("abbrev: home is /", abbrev("/src", "/"), "/src")
  t_eq("abbrev: no home", abbrev("/src", ""), "/src")
  ENVIRON["ENHANCD_USE_ABBREV"] = "1"
  t_eq("abbrev: only true turns it on", abbrev("/h/u/src", "/h/u"), "/h/u/src")
  delete ENVIRON["ENHANCD_USE_ABBREV"]

  t_false("is_arg: unset", is_arg("HYPHEN", "-"))
  t_false("is_arg: unset, empty arg", is_arg("HYPHEN", ""))
  ENVIRON["ENHANCD_ARG_HYPHEN"] = "-"
  t_true("is_arg: set", is_arg("HYPHEN", "-"))
  t_false("is_arg: other arg", is_arg("HYPHEN", "--"))
  delete ENVIRON["ENHANCD_ARG_HYPHEN"]

  t_true("enabled: unset", enabled("HYPHEN"))
  ENVIRON["ENHANCD_ENABLE_HYPHEN"] = "false"
  t_false("enabled: false", enabled("HYPHEN"))
  ENVIRON["ENHANCD_ENABLE_HYPHEN"] = "0"
  t_true("enabled: only false turns it off", enabled("HYPHEN"))
  delete ENVIRON["ENHANCD_ENABLE_HYPHEN"]

  exit t_done()
}
