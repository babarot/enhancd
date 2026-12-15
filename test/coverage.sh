#!/usr/bin/env bash
# Tells which statements of enhancd.awk the tests run.
#
#   test/coverage.sh [-v] [bats args...]
#
# The tests run as usual, but on gawk with --profile: every run of
# enhancd.awk leaves a profile, which counts how many times each statement
# ran. The profiles are summed up per function, and the statements that
# never ran are listed with -v. The default tests are the ones that call
# the awk core directly: test/unit.bats and test/core.bats. Give other bats
# files (test/cd.bats, test) to see what the behavior tests reach.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
core="${root}/functions/enhancd/lib/enhancd.awk"

verbose=0
if [[ ${1:-} == -v ]]; then
  verbose=1
  shift
fi
[[ $# -gt 0 ]] || set -- "${root}/test/unit.bats" "${root}/test/core.bats"

gawk="$(type -P gawk)" || {
  echo "coverage needs gawk" >&2
  exit 1
}
mktemp="$(type -P mktemp)"

work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT
mkdir "${work}/prof"

# The awk the tests run: gawk, profiling each run of enhancd.awk. The tests
# give the behavior tests a PATH of their own, so the paths are fixed here.
cat >"${work}/gawk" <<EOF
#!/bin/sh
for a in "\$@"; do
  case "\$a" in
  */enhancd.awk) exec "${gawk}" --profile="\$("${mktemp}" "${work}/prof/XXXXXX")" "\$@" ;;
  esac
done
exec "${gawk}" "\$@"
EOF
chmod +x "${work}/gawk"

code=0
TEST_AWK="${work}/gawk" bats "$@" >&2 || code=$?

set -- "${work}"/prof/*
if [[ ! -e $1 ]]; then
  echo "no profile was written" >&2
  exit 1
fi

# A profile prints the whole program, each function the same way in every
# run, with the count of a statement before it (none when it never ran).
# So the statements of a function line up by their order in it.
"${gawk}" -v verbose="${verbose}" '
  FNR == 1 { fn = "" }
  # The functions of enhancd.awk, from its source
  FILENAME == core {
    if (match($0, /^function [a-z_]+\(/)) {
      name = substr($0, 10, RLENGTH - 10)
      known[name] = 1
      order[++nfn] = name
    }
    next
  }
  {
    line = $0
    count = 0
    if (match(line, /^ *[0-9]+  /)) {
      count = substr(line, 1, RLENGTH) + 0
      line = substr(line, RLENGTH + 1)
    }
    sub(/^\t+/, "", line)
    sub(/ # [0-9]+$/, "", line)
    if (line ~ /^function /) {
      fn = line
      sub(/^function /, "", fn)
      sub(/\(.*/, "", fn)
      if (!(fn in known)) {
        fn = ""
      }
      k = 0
      next
    }
    if (fn == "") {
      next
    }
    if (line == "}" && $0 ~ /^\t}$/) {
      fn = ""
      next
    }
    # Only statements; braces and a bare else run nothing themselves
    if (line ~ /^(\{|\}|\} else \{|else \{|#.*)?$/) {
      next
    }
    k++
    text[fn, k] = line
    hits[fn, k] += count
    if (k > total[fn]) {
      total[fn] = k
    }
  }
  END {
    for (i = 1; i <= nfn; i++) {
      fn = order[i]
      run = 0
      for (k = 1; k <= total[fn]; k++) {
        if (hits[fn, k] > 0) {
          run++
        }
      }
      all += total[fn]
      ran += run
      printf "%-18s %3d/%-3d %5.1f%%\n", fn, run, total[fn], total[fn] ? 100 * run / total[fn] : 100
      if (verbose) {
        for (k = 1; k <= total[fn]; k++) {
          if (hits[fn, k] == 0) {
            printf "    never: %s\n", text[fn, k]
          }
        }
      }
    }
    printf "%-18s %3d/%-3d %5.1f%%\n", "total", ran, all, 100 * ran / all
  }
' core="${core}" "${core}" "$@"

exit "${code}"
