# distance, bag_distance, similar and search: the fuzzy search of the
# history by the last element of a dir

BEGIN {
  t_eq("distance: kitten", distance("kitten", "sitting", 6, 7, 100), 3)
  t_eq("distance: equal", distance("abc", "abc", 3, 3, 5), 0)
  t_eq("distance: a empty", distance("", "abc", 0, 3, 5), 3)
  t_eq("distance: b empty", distance("abc", "", 3, 0, 5), 3)
  t_eq("distance: transposed", distance("enhancd", "enhnacd", 7, 7, 100), 2)
  # Stops once every way is longer than max
  t_eq("distance: over max", distance("aaaa", "bbbb", 4, 4, 1), 2)
  t_eq("distance: non-ASCII", distance("日本", "日本語", length("日本"), length("日本語"), 100),
    length("日本語") - length("日本"))

  t_eq("bag: anagram", bag_distance("abc", "cab", 3, 3), 0)
  t_eq("bag: one other", bag_distance("abc", "abd", 3, 3), 1)
  t_eq("bag: shorter b", bag_distance("abcd", "ab", 4, 2), 2)
  t_eq("bag: repeated", bag_distance("aab", "ab", 3, 2), 1)

  t_true("similar: equal", similar("abc", "abc"))
  t_true("similar: typo", similar("enhancd", "enhnacd"))
  t_true("similar: one missing", similar("src", "sr"))
  t_false("similar: far", similar("src", "dotfiles"))
  t_false("similar: much longer", similar("sources", "sr"))
  # 1 - 3/10 is 0.7: just similar enough
  t_true("similar: at the limit", similar("abcde", "abxyz"))
  t_false("similar: under the limit", similar("abcd", "wxyz"))
  t_false("similar: empty", similar("", "abc"))

  # search takes the first of these that keeps any dir, comparing the
  # query with the last element of each dir: the same name, a name that
  # starts with it (also after a "."), a name that contains it, a name
  # similar to it. The dirs keep their order.
  n = split("/p/enhancd /q/src /p/enhnacd /r/sources / /b/enhancd", d1, " ")
  n = search(d1, n, "enhancd")
  t_eq("search: the same name, not a similar one", t_join(d1, n), "/p/enhancd|/b/enhancd")

  n = split("/p/dotfiles-backup-2026 /q/xdotfiles-archive-long /s/dots /h/.dotvim /r/dog", d2, " ")
  n = search(d2, n, "dot")
  t_eq("search: names starting with it, also after a dot", t_join(d2, n), "/p/dotfiles-backup-2026|/s/dots|/h/.dotvim")

  n = split("/p/dotfiles-backup-2026 /q/xdotfiles-archive-long /r/my-dotfiles /s/dots", d3, " ")
  n = search(d3, n, "files")
  t_eq("search: names containing it", t_join(d3, n), "/p/dotfiles-backup-2026|/q/xdotfiles-archive-long|/r/my-dotfiles")

  n = split("/p/enhancd /q/src /p/enhnacd", d4, " ")
  n = search(d4, n, "enhacnd")
  t_eq("search: similar names only when none matches as it is", t_join(d4, n), "/p/enhancd|/p/enhnacd")

  n = split("/p/enhancd /q/src", d5, " ")
  t_eq("search: none", search(d5, n, "zzzzzz"), 0)

  # The query is taken as it is, not as a regex
  n = split("/p/foo(bar) /q/[x]y /r/src", d6, " ")
  n = search(d6, n, "foo(")
  t_eq("search: parenthesis", t_join(d6, n), "/p/foo(bar)")
  n = split("/p/foo(bar) /q/[x]y /r/src", d7, " ")
  n = search(d7, n, "[x")
  t_eq("search: bracket", t_join(d7, n), "/q/[x]y")
  n = split("/p/axb-long-name /q/a.b-long-name", d8, " ")
  n = search(d8, n, "a.b")
  t_eq("search: dot", t_join(d8, n), "/q/a.b-long-name")
  n = split("/p/c++ /q/cc", d9, " ")
  n = search(d9, n, "c+")
  t_eq("search: plus", t_join(d9, n), "/p/c++")
  n = split("/p/a|b-long /q/a /r/b", d10, " ")
  n = search(d10, n, "a|b")
  t_eq("search: bar", t_join(d10, n), "/p/a|b-long")
  n = split("/p/a\\b-long /q/ab-long", d11, " ")
  n = search(d11, n, "a\\b")
  t_eq("search: backslash", t_join(d11, n), "/p/a\\b-long")

  # With a / in the query, the last elements of the dir as many as in the query
  n = split("/x/src/enhancd /y/lib/enhancd /z/src", d12, " ")
  n = search(d12, n, "src/enh")
  t_eq("search: a query with a slash", t_join(d12, n), "/x/src/enhancd")

  t_eq("last_elements: one", last_elements("/a/b/c", 1), "c")
  t_eq("last_elements: two", last_elements("/a/b/c", 2), "b/c")
  t_eq("last_elements: more than there are", last_elements("/a", 3), "/a")
  t_eq("last_elements: /", last_elements("/", 1), "")

  # Each awk compares the bytes of non-ASCII names in the same way
  n = split("/x/日本語 /x/語", d13, " ")
  n = search(d13, n, "日本")
  t_eq("search: non-ASCII", t_join(d13, n), "/x/日本語")

  exit t_done()
}
