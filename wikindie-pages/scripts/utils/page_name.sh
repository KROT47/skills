#!/bin/bash
# File name of a page, shared by new_page.sh and mv.sh.
# Source this file. The caller defines die.
#   normalize_filename "My Notes"   prints MY_NOTES.md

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
