# builtin_flags, is_builtin_flag, read_options, condition_ok and lookup: the
# options of cd, from the builtin cd and from config.ltsv

BEGIN {
  ENVIRON["SHELL"] = "/bin/sh"

  n = builtin_flags("zsh", f1, d)
  t_eq("builtin: zsh", t_join(f1, n), "-q|-s|-L|-P")
  n = builtin_flags("bash", f2, d)
  t_eq("builtin: bash", t_join(f2, n), "-L|-P")
  t_eq("builtin: fish", builtin_flags("fish", f3, d), 0)

  t_true("is_builtin: zsh -q", is_builtin_flag("zsh", "-q"))
  t_false("is_builtin: bash -q", is_builtin_flag("bash", "-q"))
  t_true("is_builtin: bash -e", is_builtin_flag("bash", "-e"))
  t_true("is_builtin: bash -@", is_builtin_flag("bash", "-@"))
  t_false("is_builtin: zsh -e", is_builtin_flag("zsh", "-e"))
  t_false("is_builtin: fish -L", is_builtin_flag("fish", "-L"))

  t_true("condition: none", condition_ok(""))
  t_true("condition: true", condition_ok("true"))
  t_false("condition: false", condition_ok("false"))
  t_false("condition: exit 3", condition_ok("exit 3"))
  t_true("condition: quotes", condition_ok("[ 'a' = 'a' ]"))
  t_true("condition: no output", condition_ok("echo noise; echo noise >&2"))
  delete ENVIRON["SHELL"]
  t_true("condition: sh without SHELL", condition_ok("true"))
  t_false("condition: sh without SHELL, false", condition_ok("false"))
  ENVIRON["SHELL"] = "/bin/sh"

  # The files of read_options come from ARGV, as in the args mode
  ARGV[20] = t_file("first.ltsv", \
    "# comment\n" \
    "// comment\n" \
    "\n" \
    " \t \n" \
    "short:-G\tlong:--ghq\tdesc:ghq\tfunc:ghq list\tformat:%/x\tcondition:true\n" \
    "short:-c\tfunc:a:b\tnolabel\n" \
    "short:-n\tlong:--nocond\tfunc:foo\tcondition:false\n" \
    "short:-f\tlong:--nofunc\n" \
    "short:-b\tfunc:foo\tformat:nopercent\n" \
    "short:-o\tfunc:first\n")
  ARGV[21] = t_file("second.ltsv", "short:-o\tfunc:second\n")
  ARGV[22] = ENVIRON["T_TMP"] "/none.ltsv"

  t_eq("read: count", read_options(20, 22, o), 7)
  t_eq("read: short", o[1, "short"], "-G")
  t_eq("read: long", o[1, "long"], "--ghq")
  t_eq("read: value with spaces", o[1, "func"], "ghq list")
  t_eq("read: value with a colon", o[2, "func"], "a:b")
  t_eq("read: no label", o[2, "nolabel"], "")
  t_eq("read: second file", o[7, "func"], "second")
  t_eq("read: no files", read_options(23, 22, o2), 0)

  lookup("bash", "-P", 20, 22, r)
  t_eq("lookup: builtin flag", r["action"], "flag")
  lookup("bash", "-G", 20, 22, r)
  t_eq("lookup: short", r["action"] "," r["command"] "," r["format"], "run,ghq list,%/x")
  lookup("bash", "--ghq", 20, 22, r)
  t_eq("lookup: long", r["action"] "," r["command"], "run,ghq list")
  lookup("bash", "-o", 20, 22, r)
  t_eq("lookup: later file wins", r["command"], "second")
  lookup("bash", "-z", 20, 22, r)
  t_eq("lookup: unknown", r["action"] "," r["message"], "error,-z: no such option")
  t_eq("lookup: res is cleared", r["command"], "")
  lookup("bash", "-q", 20, 22, r)
  t_eq("lookup: zsh flag on bash", r["message"], "-q: no such option")
  lookup("bash", "-n", 20, 22, r)
  t_eq("lookup: condition", r["message"], "-n: does not meet 'false'")
  lookup("bash", "-f", 20, 22, r)
  t_eq("lookup: no func", r["message"], "-f: 'func' label is required")
  lookup("bash", "-b", 20, 22, r)
  t_eq("lookup: bad format", r["message"], "-b: 'format' label needs to include '%' (selected line)")

  exit t_done()
}
