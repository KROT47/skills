#!/bin/bash
# Check that mv.sh moves pages with their sections and children, and updates links.
# Create a temporary wiki for each check and compare files after the move.
# Exit 0 when every check passes. Print one line per check.
# Run from the wikindie-pages skill directory
#   ./scripts/tests/mv.test.sh

set -euo pipefail

scripts_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
mv_page="$scripts_dir/mv.sh"
work="$(mktemp -d)"
out="$work/out"
err="$work/err"
status=0
failures=0
trap 'rm -rf "$work"' EXIT

pass() {
  printf 'PASS: %s\n' "$1"
}

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  failures=$((failures + 1))
}

new_wiki() {
  cd "$work"
  rm -rf checkout
  mkdir -p checkout/wiki
  cd checkout
}

put() {
  mkdir -p "$(dirname -- "$1")"
  printf '%s\n' "${@:2}" >"$1"
}

run() {
  set +e
  "$mv_page" "$@" >"$out" 2>"$err" </dev/null
  status=$?
  set -e
}

moves() {
  local label="$1"
  shift
  run "$@"
  if [[ "$status" -eq 0 && ! -s "$err" ]]; then
    pass "$label"
  else
    fail "$label (status $status)"
    cat "$err" >&2
  fi
}

# Nothing may change when the command refuses.
refuses() {
  local label="$1" text="$2" before after
  shift 2
  before="$(find wiki -type f -exec cksum {} + | sort)"
  run "$@"
  after="$(find wiki -type f -exec cksum {} + | sort)"
  if [[ "$status" -eq 1 && "$before" == "$after" ]] && grep -F -- "$text" "$err" >/dev/null; then
    pass "$label"
  else
    fail "$label (status $status)"
    cat "$err" >&2
  fi
}

says() {
  local label="$1" file="$2"
  shift 2
  if [[ -f "$file" ]] && diff -u <(printf '%s\n' "$@") "$file" >&2; then
    pass "$label"
  else
    fail "$label ($file)"
  fi
}

gone() {
  if [[ ! -e "$2" ]]; then pass "$1"; else fail "$1"; fi
}

attachment=".wikindie/attachments/pg_11111111111111111111111111111111/x.png"

new_wiki
if "$mv_page" --help | grep -F -- "--parent-dir" >/dev/null; then pass "help"; else fail "help"; fi

put wiki/NOTES.md '---' 'id: pg_1' '---' "![x](../wiki/$attachment)" "![x](./$attachment#w=300)" '![y](./y%20\(1\).png)' '[o](OTHER.md#a "T")' '[g](./Guide/_Index.md)' '[w](https://a.b/OTHER.md)' '`[o](OTHER.md)`' '```' '[o](OTHER.md)' '```' '[gone](./GONE.md)' '[code](../src/a.ts#L1)'
put src/a.ts x
put "wiki/$attachment" x
put 'wiki/y (1).png' y
put wiki/OTHER.md '[n](./NOTES.md#h)' '[n](NOTES)' '[[NOTES|n]] [[NOTES#h]] [[NOTES_2]]' '[r]: <NOTES.md>' '<a href="NOTES.md">n</a>' '![x](./x.png)'
put wiki/Guide/_Index.md '[n](../NOTES.md)' '[o](../OTHER.md)'
moves "a leaf moves under an index page" --from wiki/NOTES.md --parent-dir wiki/Guide
says "links from a moved page" wiki/Guide/NOTES.md '---' 'id: pg_1' '---' "![x](../$attachment)" "![x](../$attachment#w=300)" '![y](../y%20%281%29.png)' '[o](../OTHER.md#a "T")' '[g](./_Index.md)' '[w](https://a.b/OTHER.md)' '`[o](OTHER.md)`' '```' '[o](OTHER.md)' '```' '[gone](./GONE.md)' '[code](../../src/a.ts#L1)'
says "links to a moved page" wiki/OTHER.md '[n](./Guide/NOTES.md#h)' '[n](./Guide/NOTES)' '[[Guide/NOTES|n]] [[Guide/NOTES#h]] [[NOTES_2]]' '[r]: <./Guide/NOTES.md>' '<a href="./Guide/NOTES.md">n</a>' '![x](./x.png)'
says "links from the new parent" wiki/Guide/_Index.md '[n](./NOTES.md)' '[o](../OTHER.md)'
says "the output names the page and the changed files" "$out" 'wiki/Guide/NOTES.md' 'updated Guide/NOTES.md' 'updated Guide/_Index.md' 'updated OTHER.md'
gone "the old file is gone" wiki/NOTES.md

new_wiki
put wiki/Guide/_Index.md '![x](./x.png)' '[t](./TOPIC.md)' '[o](../OTHER.md)'
put wiki/Guide/x.png x
put wiki/Guide/TOPIC.md "![x](../$attachment)" '[g](./_Index.md)'
put "wiki/$attachment" x
put wiki/OTHER.md '[t](./Guide/TOPIC.md) ![x](Guide/x.png) [g](./Guide/)'
put wiki/Area/_Index.md 'area'
moves "an index page moves and is renamed" --from wiki/Guide/ --parent-dir wiki/Area --name Manual
says "links inside a moved directory stay" wiki/Area/Manual/_Index.md '![x](./x.png)' '[t](./TOPIC.md)' '[o](../../OTHER.md)'
says "attachments of a child" wiki/Area/Manual/TOPIC.md "![x](../../$attachment)" '[g](./_Index.md)'
says "links into a moved directory" wiki/OTHER.md '[t](./Area/Manual/TOPIC.md) ![x](./Area/Manual/x.png) [g](./Area/Manual/)'

new_wiki
put wiki/PAGE.md '---' 'sections:' '  - title: S' '    path: _sections/s.md' '---' 'x'
put wiki/PAGE/_sections/s.md "![x](../../$attachment)" '[o](./OTHER.md)' '[t](t.md)'
put wiki/PAGE/_sections/t.md 't'
put "wiki/$attachment" x
put wiki/OTHER.md 'o'
put wiki/Guide.md '[p](./PAGE.md)' "![x](./$attachment)"
moves "a leaf with sections moves under a leaf" --from wiki/PAGE.md --parent-dir wiki/Guide --name "New page"
says "the leaf parent becomes an index page" wiki/Guide/_Index.md '[p](./NEW_PAGE.md)' "![x](../$attachment)"
says "sections move along" wiki/Guide/NEW_PAGE/_sections/s.md "![x](../../../$attachment)" '[o](../OTHER.md)' '[t](t.md)'
gone "no section directory is left behind" wiki/PAGE
gone "the leaf parent file is gone" wiki/Guide.md

new_wiki
put wiki/notes.md '[n](./notes.md)'
moves "a rename that only changes case" --from wiki/notes.md --parent-dir wiki --name Notes
if [[ "$(ls wiki)" == "NOTES.md" ]]; then pass "the new case is on disk"; else fail "the new case is on disk"; fi

new_wiki
put wiki/guide/_Index.md '[t](./T.md)'
put wiki/T.md '[g](./guide/_Index.md) [[guide]]'
put wiki/guide/T.md 't'
moves "a directory rename that only changes case" --from wiki/guide --parent-dir wiki --name Guide
says "links follow the new case" wiki/T.md '[g](./Guide/_Index.md) [[Guide]]'
if [[ "$(ls wiki)" == "$(printf 'Guide\nT.md')" ]]; then pass "the new directory case is on disk"; else fail "the new directory case is on disk"; fi

new_wiki
put wiki/A.md 'a'
put wiki/B.md 'b'
put wiki/G/_Index.md 'g'
put wiki/G/A/_Index.md 'taken'
put wiki/G/_sections/s.md 's'
put wiki/Loose/x.txt 'x'
put outside/_Index.md 'o'
refuses "a taken name" "already exists" --from wiki/A.md --parent-dir wiki --name B
refuses "a name taken by a directory" "already exists" --from wiki/A.md --parent-dir wiki/G
refuses "a page into itself" "into itself" --from wiki/G --parent-dir wiki/G/A
refuses "the same place" "already at" --from wiki/A.md --parent-dir wiki
refuses "a missing page" "does not exist" --from wiki/NO.md --parent-dir wiki/G
refuses "a missing parent" "does not exist" --from wiki/A.md --parent-dir wiki/No
refuses "a parent that is not a page" "no _Index.md" --from wiki/A.md --parent-dir wiki/Loose
refuses "a directory that is not a page" "no _Index.md" --from wiki/Loose --parent-dir wiki/G
refuses "a parent outside the wiki" "outside the wiki" --from wiki/A.md --parent-dir outside
refuses "the wiki root" "not a page" --from wiki --parent-dir outside
refuses "a section" "is a section" --from wiki/G/_sections/s.md --parent-dir wiki
refuses "a slash in a name" "without a slash" --from wiki/G --parent-dir wiki --name a/b
refuses "missing options" "--parent-dir is required" --from wiki/A.md

if [[ "$failures" -ne 0 ]]; then
  printf '%s check(s) failed\n' "$failures" >&2
  exit 1
fi

printf 'All checks passed\n'
