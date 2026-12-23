#!/bin/bash
# Check that new_page.sh creates a Wikindie page with a valid id and title.
# Create temporary pages and compare their files, titles, and error cases.
# Exit 0 when every check passes. Print one line per check.
# Run from the wikindie-pages skill directory
#   ./scripts/utils/new_page.test.sh

set -euo pipefail

utils_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
new_page="$(cd "$utils_dir/.." && pwd)/new_page.sh"
work="$(mktemp -d)"
stdout_file=""
stderr_file=""
status=0
failures=0

cleanup() {
  rm -rf "$work"
  if [[ -n "${stdout_file:-}" ]]; then
    rm -f "$stdout_file"
  fi
  if [[ -n "${stderr_file:-}" ]]; then
    rm -f "$stderr_file"
  fi
}
trap cleanup EXIT

pass() {
  printf 'PASS: %s\n' "$1"
}

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  failures=$((failures + 1))
}

run() {
  if [[ -n "${stdout_file:-}" ]]; then
    rm -f "$stdout_file"
  fi
  if [[ -n "${stderr_file:-}" ]]; then
    rm -f "$stderr_file"
  fi
  stdout_file="$(mktemp)"
  stderr_file="$(mktemp)"
  set +e
  "$@" >"$stdout_file" 2>"$stderr_file"
  status=$?
  set -e
}

assert_status() {
  local expected="$1"
  local label="$2"
  if [[ "$status" -eq "$expected" ]]; then
    pass "$label"
  else
    fail "$label (status $status, expected $expected)"
    cat "$stderr_file" >&2
  fi
}

assert_stderr_has() {
  local label="$1"
  local text="$2"
  if grep -F -- "$text" "$stderr_file" >/dev/null; then
    pass "$label"
  else
    fail "$label"
    cat "$stderr_file" >&2
  fi
}

assert_stdout_equals() {
  local label="$1"
  local expected="$2"
  local actual
  actual="$(cat "$stdout_file")"
  if [[ "$actual" == "$expected" ]]; then
    pass "$label"
  else
    fail "$label (stdout '$actual')"
  fi
}

write_expected_page() {
  local dest="$1"
  local page_id="$2"
  local title_line="$3"
  local heading="$4"
  {
    printf '%s\n' "---"
    printf 'id: %s\n' "$page_id"
    printf 'title: %s\n' "$title_line"
    printf '%s\n' "---"
    printf '\n'
    printf '# %s\n' "$heading"
  } >"$dest"
}

assert_page() {
  local label="$1"
  local file="$2"
  local title_line="$3"
  local heading="$4"
  local page_id expected

  if [[ ! -f "$file" ]]; then
    fail "$label (missing $file)"
    return
  fi

  page_id="$(sed -n 's/^id: //p' "$file")"
  if [[ ! "$page_id" =~ ^pg_[a-f0-9]{32}$ ]]; then
    fail "$label (id '$page_id')"
    return
  fi

  expected="$work/expected.md"
  write_expected_page "$expected" "$page_id" "$title_line" "$heading"
  if diff -u "$expected" "$file"; then
    pass "$label"
  else
    fail "$label"
  fi
}

mkdir -p "$work/help-cwd"
set +e
(
  cd "$work/help-cwd"
  env -i PATH="/usr/bin:/bin" "$new_page" --help <&-
) >"$work/help-out.txt" 2>"$work/help-err.txt"
help_status=$?
set -e
if [[ "$help_status" -eq 0 ]]; then
  pass "help exits 0 with stdin closed and no settings"
else
  fail "help exits 0 with stdin closed and no settings"
fi
if [[ ! -s "$work/help-err.txt" ]]; then
  pass "help writes nothing to stderr"
else
  fail "help writes nothing to stderr"
  cat "$work/help-err.txt" >&2
fi
if grep -F -- "--parent-dir" "$work/help-out.txt" >/dev/null; then
  pass "help includes --parent-dir"
else
  fail "help includes --parent-dir"
fi
if grep -F -- "--name" "$work/help-out.txt" >/dev/null; then
  pass "help includes --name"
else
  fail "help includes --name"
fi
if grep -F -- "--parent-dir wiki/Guide --name Notes.md" "$work/help-out.txt" >/dev/null; then
  pass "help shows the Notes example"
else
  fail "help shows the Notes example"
fi
if grep -F -- '--parent-dir wiki --name "My Notes"' "$work/help-out.txt" >/dev/null; then
  pass "help shows the optional name example"
else
  fail "help shows the optional name example"
fi
if grep -F -- "--parent-dir wiki/Guide --name _Index" "$work/help-out.txt" >/dev/null; then
  pass "help shows the index page example"
else
  fail "help shows the index page example"
fi
if [[ -z "$(find "$work/help-cwd" -mindepth 1 -print)" ]]; then
  pass "help creates no files"
else
  fail "help creates no files"
fi

set +e
(
  cd /tmp
  env -i PATH="/usr/bin:/bin" "$new_page" --help <&- >"$work/help-outside.txt" 2>"$work/help-outside.err"
)
help_outside_status=$?
set -e
if [[ "$help_outside_status" -eq 0 && ! -s "$work/help-outside.err" ]]; then
  pass "help from outside the repository exits 0"
else
  fail "help from outside the repository exits 0"
fi

run "$new_page" </dev/null
assert_status 1 "missing flags fail"
assert_stderr_has "missing parent dir is named" "--parent-dir is required"
assert_stderr_has "missing name is named" "--name is required"

run "$new_page" --parent-dir "$work" </dev/null
assert_status 1 "missing name fails"
assert_stderr_has "missing name is named when parent dir is set" "--name is required"

run "$new_page" --nope --parent-dir "$work" --name Notes.md </dev/null
assert_status 1 "unknown option fails"
assert_stderr_has "unknown option is named" "unknown option: --nope"

run "$new_page" --name 'a/b.md' --parent-dir "$work/not-created" </dev/null
assert_status 1 "a path in --name fails before creating a parent"
if [[ ! -e "$work/not-created" ]]; then
  pass "an invalid name does not create the parent directory"
else
  fail "an invalid name does not create the parent directory"
fi

mkdir -p "$work/checkout"
set +e
(
  cd "$work/checkout"
  "$new_page" --parent-dir wiki --name Notes.md
) >"$work/root.out" 2>"$work/root.err"
root_status=$?
set -e
if [[ "$root_status" -eq 0 && -d "$work/checkout/wiki" ]]; then
  pass "creates the wiki root when it is missing"
else
  fail "creates the wiki root when it is missing"
  cat "$work/root.err" >&2
fi
if [[ "$(cat "$work/root.out")" == "wiki/NOTES.md" ]]; then
  pass "prints the page path under the created wiki root"
else
  fail "prints the page path under the created wiki root"
fi
assert_page "page in a created wiki root has id and title" "$work/checkout/wiki/NOTES.md" '"NOTES"' "NOTES"
if [[ ! -e "$work/checkout/wiki/_Index.md" ]]; then
  pass "the wiki root has no index page"
else
  fail "the wiki root has no index page"
fi

mkdir -p "$work/nest"
set +e
(
  cd "$work/nest"
  "$new_page" --parent-dir wiki/Guide/Deep --name Topic
) >"$work/nest.out" 2>"$work/nest.err"
nest_status=$?
set -e
if [[ "$nest_status" -eq 0 && "$(cat "$work/nest.out")" == "wiki/Guide/Deep/TOPIC.md" && ! -s "$work/nest.err" ]]; then
  pass "creates a page in a new nested directory"
else
  fail "creates a page in a new nested directory"
  cat "$work/nest.err" >&2
fi
if [[ ! -e "$work/nest/wiki/_Index.md" ]]; then
  pass "a new wiki root still has no index page"
else
  fail "a new wiki root still has no index page"
fi
assert_page "a new nested directory has an index page" "$work/nest/wiki/Guide/_Index.md" '"Guide"' "Guide"
assert_page "a new deeper directory has an index page" "$work/nest/wiki/Guide/Deep/_Index.md" '"Deep"' "Deep"
assert_page "the nested page has id and title" "$work/nest/wiki/Guide/Deep/TOPIC.md" '"TOPIC"' "TOPIC"
guide_index_id="$(sed -n 's/^id: //p' "$work/nest/wiki/Guide/_Index.md")"
deep_index_id="$(sed -n 's/^id: //p' "$work/nest/wiki/Guide/Deep/_Index.md")"
topic_id="$(sed -n 's/^id: //p' "$work/nest/wiki/Guide/Deep/TOPIC.md")"
if [[ "$guide_index_id" != "$deep_index_id" && "$guide_index_id" != "$topic_id" && "$deep_index_id" != "$topic_id" ]]; then
  pass "each new index and page gets its own id"
else
  fail "each new index and page gets its own id"
fi

run "$new_page" --parent-dir "$work/nest/wiki/Fresh" --name _Index </dev/null
assert_status 0 "creates an index page for a new directory"
assert_page "the requested index is the directory index" "$work/nest/wiki/Fresh/_Index.md" '"Fresh"' "Fresh"
if [[ "$(find "$work/nest/wiki/Fresh" -mindepth 1 -print | wc -l | tr -d ' ')" == "1" ]]; then
  pass "a requested index is written once"
else
  fail "a requested index is written once"
fi

printf 'not a directory\n' >"$work/parent-file"
run "$new_page" --parent-dir "$work/parent-file" --name Notes.md </dev/null
assert_status 1 "a file parent fails"
assert_stderr_has "file parent is rejected" "parent directory is not a directory"

mkdir -p "$work/wiki/Guide"
run "$new_page" --name 'Nested/Notes.md' --parent-dir "$work/wiki/Guide" </dev/null
assert_status 1 "a path in --name fails"
assert_stderr_has "slash in --name is rejected" "--name must be a file name without a slash"
if [[ ! -e "$work/wiki/Guide/Nested" ]]; then
  pass "a path in --name creates nothing"
else
  fail "a path in --name creates nothing"
fi

set +e
(
  cd "$work"
  "$new_page" --parent-dir wiki/Guide --name Notes.md
) >"$work/leaf.out" 2>"$work/leaf.err"
leaf_status=$?
set -e
if [[ "$leaf_status" -eq 0 ]]; then
  pass "creates a leaf page"
else
  fail "creates a leaf page"
  cat "$work/leaf.err" >&2
fi
if [[ "$(cat "$work/leaf.out")" == "wiki/Guide/NOTES.md" && ! -s "$work/leaf.err" ]]; then
  pass "prints the created leaf path and nothing else"
else
  fail "prints the created leaf path and nothing else"
fi
assert_page "leaf page has id and title" "$work/wiki/Guide/NOTES.md" '"NOTES"' "NOTES"
if [[ ! -e "$work/wiki/Guide/_Index.md" ]]; then
  pass "an existing directory does not gain an index page"
else
  fail "an existing directory does not gain an index page"
fi

run "$new_page" --name "My Notes" --parent-dir "$work/wiki" </dev/null
assert_status 0 "a spaced name creates an upper snake case file"
assert_stdout_equals "a spaced name prints the upper snake case path" "$work/wiki/MY_NOTES.md"
assert_page "a spaced name is the title" "$work/wiki/MY_NOTES.md" '"MY NOTES"' "MY NOTES"

run "$new_page" --parent-dir "$work/wiki/Guide/" --name 'my-document-2' </dev/null
assert_status 0 "a hyphenated name creates an upper snake case file"
assert_page "hyphens and digits stay in the upper snake case name" "$work/wiki/Guide/MY_DOCUMENT_2.md" '"MY DOCUMENT 2"' "MY DOCUMENT 2"

dated() {
  local label="$1" name="$2" file="$3" title="$4"
  run "$new_page" --parent-dir "$work/wiki/Dated" --name "$name" </dev/null
  assert_page "$label" "$work/wiki/Dated/$file" "\"$title\"" "$title"
}
dated "a short date stays out of the title" 26_05_02_PLAN 26_05_02_PLAN.md "PLAN"
dated "a full date stays out of the title" "2026-02-01 Release notes" 2026_02_01_RELEASE_NOTES.md "RELEASE NOTES"
dated "a date with the day first stays out of the title" "01.08.2026 Report" 01_08_2026_REPORT.md "REPORT"
dated "a date without separators stays out of the title" "20260908 Report" 20260908_REPORT.md "REPORT"
dated "a name that is only a date is the title" 2026-02-01 2026_02_01.md "2026_02_01"
dated "numbers that are not a date stay in the title" "26 13 32 Plan" 26_13_32_PLAN.md "26 13 32 PLAN"
run "$new_page" --parent-dir "$work/wiki/26_05_02_BIG_PLAN" --name _Index </dev/null
assert_page "an index title leaves out the date of its directory" "$work/wiki/26_05_02_BIG_PLAN/_Index.md" '"BIG PLAN"' "BIG PLAN"

run "$new_page" --parent-dir "$work/wiki" --name '???' </dev/null
assert_status 1 "a name without letters or digits fails"
assert_stderr_has "a name without letters or digits is rejected" "Latin letter or digit"
if [[ ! -e "$work/wiki/???.md" ]]; then
  pass "a name without letters or digits creates no file"
else
  fail "a name without letters or digits creates no file"
fi

mkdir -p "$work/My Guide"
run "$new_page" --parent-dir "$work/My Guide" --name _Index.md </dev/null
assert_status 0 "creates an index page"
assert_page "index title is the parent directory name" "$work/My Guide/_Index.md" '"My Guide"' "My Guide"

run "$new_page" --parent-dir "$work/wiki" --name Other.md </dev/null
assert_status 0 "creates a second page"
first_id="$(sed -n 's/^id: //p' "$work/wiki/Guide/NOTES.md")"
second_id="$(sed -n 's/^id: //p' "$work/wiki/OTHER.md")"
if [[ "$first_id" != "$second_id" && "$second_id" =~ ^pg_[a-f0-9]{32}$ ]]; then
  pass "each page gets its own id"
else
  fail "each page gets its own id"
fi

printf 'keep\n' >"$work/wiki/Guide/NOTES.md"
run "$new_page" --parent-dir "$work/wiki/Guide" --name notes.md </dev/null
assert_status 1 "an existing page is rejected"
assert_stderr_has "the existing page path is named" "page already exists"
if [[ "$(cat "$work/wiki/Guide/NOTES.md")" == "keep" ]]; then
  pass "an existing page is left unchanged"
else
  fail "an existing page is left unchanged"
fi

if [[ "$failures" -ne 0 ]]; then
  printf '%s check(s) failed\n' "$failures" >&2
  exit 1
fi

printf 'All checks passed\n'
