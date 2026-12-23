#!/bin/bash
# File name and title of a page, shared by new_page.sh and mv.sh.
# Source this file. The caller defines die.
#   normalize_filename "My Notes"   prints MY_NOTES.md
#   title_from_name 26_05_02_MY_PLAN   prints MY PLAN

upper_snake_stem() {
  local stem="$1"
  local snake

  snake="$(printf '%s' "$stem" | LC_ALL=C tr '[:lower:]' '[:upper:]' | LC_ALL=C tr -c 'A-Z0-9' '_' | LC_ALL=C tr -s '_')"
  while [[ "$snake" == _* ]]; do
    snake="${snake#_}"
  done
  while [[ "$snake" == *_ ]]; do
    snake="${snake%_}"
  done
  printf '%s\n' "$snake"
}

normalize_filename() {
  local raw="$1"
  local stem stem_lower snake

  if [[ "$raw" == */* || "$raw" == *\\* ]]; then
    die "--name must be a file name without a slash. Pass only the page file name."
  fi
  if [[ "$raw" =~ [[:cntrl:]] ]]; then
    die "--name must be a single-line file name. Pass the page file name again."
  fi
  if [[ -z "${raw//[[:space:]]/}" || "$raw" == "." || "$raw" == ".." ]]; then
    die "--name requires a file name. Pass the page file name."
  fi

  stem="$raw"
  stem_lower="$(printf '%s' "$stem" | LC_ALL=C tr '[:upper:]' '[:lower:]')"
  if [[ "$stem_lower" == *.md ]]; then
    stem="${stem%???}"
    stem_lower="${stem_lower%???}"
  fi
  # Wikindie index files use this spelling, not an upper snake case name.
  if [[ "$stem_lower" == "_index" ]]; then
    printf '%s\n' "_Index.md"
    return
  fi

  if ! snake="$(upper_snake_stem "$stem")"; then
    exit 1
  fi
  if [[ ! "$snake" =~ ^[A-Z0-9]+(_[A-Z0-9]+)*$ ]]; then
    die "--name must include a Latin letter or digit. Pass a name such as My Notes."
  fi

  printf '%s\n' "${snake}.md"
}

# Title of a page made from its name. Underscores become spaces.
# A date at the start is removed together with the separators after it:
#   YYYY_MM_DD  2026_02_01_RELEASE_NOTES  -> RELEASE NOTES
#   YY_MM_DD    26_05_02_PLAN             -> PLAN
#   DD_MM_YYYY  01_08_2026_REPORT         -> REPORT
#   YYYYMMDD    20260908_REPORT           -> REPORT
# The separator is "_", "-", "." or a space, the same between all parts of the date.
# Day and month may be swapped.
# Kept in the title:
#   only a date              2026_02_01      -> 2026_02_01
#   a date not at the start  PLAN_26_05_02   -> PLAN 26 05 02
#   no day                   2026_02_REPORT  -> 2026 02 REPORT
#   not a date               26_13_32_PLAN   -> 26 13 32 PLAN
#   a version                1_2_3_RELEASE   -> 1 2 3 RELEASE
# Wikindie follows the same rule in packages/backend/src/lib/pageTitle.ts.
title_from_name() {
  local name="$1"
  local rest="" a="" b=""

  if [[ "$name" =~ ^([0-9]{4}|[0-9]{2})([-_.\ ])([0-9]{2})([-_.\ ])([0-9]{2})[-_.\ ]+(.*)$ && "${BASH_REMATCH[2]}" == "${BASH_REMATCH[4]}" ]]; then
    a="${BASH_REMATCH[3]}" b="${BASH_REMATCH[5]}" rest="${BASH_REMATCH[6]}"
  elif [[ "$name" =~ ^([0-9]{2})([-_.\ ])([0-9]{2})([-_.\ ])[0-9]{4}[-_.\ ]+(.*)$ && "${BASH_REMATCH[2]}" == "${BASH_REMATCH[4]}" ]]; then
    a="${BASH_REMATCH[1]}" b="${BASH_REMATCH[3]}" rest="${BASH_REMATCH[5]}"
  elif [[ "$name" =~ ^(19|20)[0-9]{2}([0-9]{2})([0-9]{2})[-_.\ ]+(.*)$ ]]; then
    a="${BASH_REMATCH[2]}" b="${BASH_REMATCH[3]}" rest="${BASH_REMATCH[4]}"
  fi

  # Day and month come in either order.
  if [[ -n "$rest" ]] && ((10#$a >= 1 && 10#$b >= 1 && 10#$a <= 31 && 10#$b <= 31 && (10#$a <= 12 || 10#$b <= 12))); then
    name="$rest"
  elif [[ "$name" =~ ^[-_.\ 0-9]+$ ]]; then
    printf '%s\n' "$name"
    return
  fi
  printf '%s\n' "${name//_/ }"
}
