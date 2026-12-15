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

  n = split("/p/enhancd /q/src /p/enhnacd /r/sources /", d1, " ")
  n = search(d1, n, "enhancd")
  t_eq("search: similar ones in order", t_join(d1, n), "/p/enhancd|/p/enhnacd")

  n = split("/a/enhancd /b/enhancd", d2, " ")
  t_eq("search: same last element twice", search(d2, n, "enhancd"), 2)

  # Not similar, but the last element starts with the query (after at most
  # one character)
  n = split("/p/dotfiles-backup-2026 /q/xdotfiles-archive-long /r/my-dotfiles-archive", d3, " ")
  n = search(d3, n, "dot")
  t_eq("search: regex when none is similar", t_join(d3, n), "/p/dotfiles-backup-2026|/q/xdotfiles-archive-long")

  n = split("/p/dotfiles-backup-2026 /s/dots", d4, " ")
  n = search(d4, n, "dot")
  t_eq("search: similar ones win over regex", t_join(d4, n), "/s/dots")

  n = split("/p/enhancd /q/src", d5, " ")
  t_eq("search: none", search(d5, n, "zzzzzz"), 0)

  exit t_done()
}
