#!/bin/bash
# Move or rename a Wikindie page on disk.
# Take its sections and children along, and update relative links in every Markdown file of the wiki.
# Turn a leaf parent into an index page. Keep page ids.
# Print the new path, then one line for each file whose links were updated.
# Run from the checkout or task worktree that contains wiki/
#   <wikindie-pages>/scripts/mv.sh --from wiki/NOTES.md --parent-dir wiki/Guide
#   <wikindie-pages>/scripts/mv.sh --from wiki/Guide/Deep --parent-dir wiki --name Shallow

set -euo pipefail

# cd must not print a CDPATH match into a path.
unset CDPATH

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() {
  cat <<'EOF'
Move or rename a Wikindie page.

Move the page with its sections and children. Update relative links and
[[wiki links]] to and from it in every Markdown file of the wiki. Code is left
as it is. Print the new path, then "updated <file>" for each file with new links.
Paths are relative to the current working directory.

Usage:
  mv.sh --from <page> --parent-dir <dir> [--name <name>]

Options:
  --from <page>       Page file (wiki/NOTES.md) or index directory (wiki/Guide)
  --parent-dir <dir>  Directory that will contain the page: the wiki root or a page.
                      The leaf page Guide.md becomes Guide/_Index.md
  --name <name>       New name. Without it the page keeps its name
  --help              Show this help and exit

A leaf name is stored as UPPER_SNAKE_CASE.md, as new_page.sh does. A directory
name is stored as given.

Requires perl. Changes nothing when the destination exists. Files outside the
wiki are not updated.

Examples:
  mv.sh --from wiki/NOTES.md --parent-dir wiki/Guide
  mv.sh --from wiki/NOTES.md --parent-dir wiki --name "Meeting Notes"
  mv.sh --from wiki/Guide/Deep --parent-dir wiki --name Shallow
EOF
}

die() {
  echo "error: $*" >&2
  exit 1
}

# shellcheck source=utils/page_name.sh
source "$script_dir/utils/page_name.sh"

# The nearest directory named wiki that contains the path.
wiki_root_of() {
  local cursor="$1"

  while [[ "$cursor" != "/" ]]; do
    if [[ "$(basename -- "$cursor")" == "wiki" ]]; then
      printf '%s\n' "$cursor"
      return
    fi
    cursor="$(dirname -- "$cursor")"
  done
}

absolute_dir() {
  (cd -- "$1" && pwd -L)
}

is_taken() {
  local dest="$1"
  local source="$2"

  # A rename that only changes case finds the page itself.
  [[ (-e "$dest" || -L "$dest") && ! "$dest" -ef "$source" ]]
}

# Unlike mv, never moves into an existing directory, and renames when only the case differs.
rename_path() {
  perl -e 'rename $ARGV[0], $ARGV[1] or die "error: cannot move $ARGV[0] to $ARGV[1]: $!\n"' "$1" "$2"
}

main() {
  local from="" parent_dir="" name=""

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --from | --parent-dir | --name)
        if [[ $# -lt 2 || "$2" == --* || -z "$2" ]]; then
          die "$1 requires a value. Run with --help for usage."
        fi
        case "$1" in
          --from) from="${2%/}" ;;
          --parent-dir) parent_dir="${2%/}" ;;
          --name) name="$2" ;;
        esac
        shift 2
        ;;
      *)
        die "unknown argument: $1. Run with --help for usage."
        ;;
    esac
  done
  if [[ -z "$from" ]]; then
    die "--from is required. Pass the page to move."
  fi
  if [[ -z "$parent_dir" ]]; then
    die "--parent-dir is required. Pass the directory that will contain the page. To rename in place, pass its current directory."
  fi
  if ! command -v perl >/dev/null 2>&1; then
    die "perl is required to update links. Install perl, then run the command again."
  fi

  # The page: a leaf file, or the directory of an index page.
  local kind source stem
  if [[ "$(basename -- "$from")" == "_Index.md" ]]; then
    from="$(dirname -- "$from")"
  fi
  if [[ -d "$from" ]]; then
    kind="index"
    source="$(absolute_dir "$from")"
    if [[ ! -f "$source/_Index.md" ]]; then
      die "$from has no _Index.md, so it is not a page. Pass a page with --from."
    fi
    stem="$source"
  elif [[ -f "$from" && "$from" == *.md ]]; then
    kind="leaf"
    source="$(absolute_dir "$(dirname -- "$from")")/$(basename -- "$from")"
    stem="${source%.md}"
  else
    die "page does not exist: $from. Pass a Markdown file or a directory with _Index.md."
  fi

  local root
  root="$(wiki_root_of "$(dirname -- "$source")")"
  if [[ -z "$root" ]]; then
    die "$from is not a page inside a wiki directory. Pass a page below wiki/."
  fi
  if [[ "$source" == */_sections/* ]]; then
    die "$from is a section, not a page. Move the page that owns it."
  fi

  # The parent: the wiki root, an index page, or a leaf that becomes one.
  local parent convert=0
  if [[ -d "$parent_dir" ]]; then
    parent="$(absolute_dir "$parent_dir")"
  elif [[ -f "$parent_dir.md" ]]; then
    parent="$(absolute_dir "$(dirname -- "$parent_dir")")/$(basename -- "$parent_dir")"
  else
    die "parent page does not exist: $parent_dir. Create it with new_page.sh --parent-dir $parent_dir --name _Index, then run the command again."
  fi
  if [[ "$parent" != "$root" && "$parent" != "$root"/* ]]; then
    die "$parent_dir is outside the wiki of the page. Pass a directory inside $root."
  fi
  if [[ "$parent" == */_sections || "$parent" == */_sections/* || "$parent" == */.* ]]; then
    die "$parent_dir cannot contain pages. Pass the wiki root or a page."
  fi
  if [[ "$parent" == "$stem" || "$parent" == "$stem"/* ]]; then
    die "a page cannot move into itself. Pass a parent outside $from."
  fi
  if [[ "$parent" != "$root" && ! -f "$parent/_Index.md" ]]; then
    if [[ ! -f "$parent.md" ]]; then
      die "$parent_dir has no _Index.md, so it is not a page. Create it with new_page.sh --parent-dir $parent_dir --name _Index, then run the command again."
    fi
    convert=1
  fi

  local new_stem dest filename
  if [[ -z "$name" ]]; then
    new_stem="$parent/$(basename -- "$stem")"
  elif [[ "$kind" == "leaf" ]]; then
    if ! filename="$(normalize_filename "$name")"; then
      exit 1
    fi
    if [[ "$filename" == "_Index.md" ]]; then
      die "a leaf page cannot be named _Index. Pass another --name."
    fi
    new_stem="$parent/${filename%.md}"
  else
    if [[ "$name" == */* || "$name" == *\\* || "$name" == .* || "$name" == _sections || "$name" == *.md || "$name" =~ [[:cntrl:]] || -z "${name//[[:space:]]/}" ]]; then
      die "--name must be a directory name without a slash, a leading dot or .md. Pass only the page name."
    fi
    new_stem="$parent/$name"
  fi
  if [[ "$new_stem" == "$stem" ]]; then
    die "the page is already at $from. Pass another --parent-dir or --name."
  fi

  # The file and the directory of a page share its path, so both must be free.
  if is_taken "$new_stem.md" "$stem.md" || is_taken "$new_stem" "$stem"; then
    die "page already exists: ${new_stem#"$root"/}. Choose another --name or --parent-dir."
  fi

  local pairs=()
  if [[ "$convert" -eq 1 ]]; then
    mkdir -p -- "$parent"
    rename_path "$parent.md" "$parent/_Index.md"
    pairs+=("${parent#"$root"/}.md" "${parent#"$root"/}/_Index.md")
  fi
  if [[ "$kind" == "leaf" ]]; then
    dest="$new_stem.md"
    rename_path "$source" "$dest"
    pairs+=("${source#"$root"/}" "${dest#"$root"/}")
    # Sections of a leaf lie in a directory next to it.
    if [[ -d "$stem" ]]; then
      rename_path "$stem" "$new_stem"
    fi
  else
    dest="$new_stem"
    rename_path "$source" "$dest"
  fi
  pairs+=("${stem#"$root"/}" "${new_stem#"$root"/}")

  local shown="${parent_dir}/$(basename -- "$dest")"
  printf '%s\n' "$shown"
  if ! perl "$script_dir/utils/update_links.pl" "$root" "${pairs[@]}"; then
    die "the page moved to $shown, but its links were not all updated. Check the links in the wiki."
  fi
}

for arg in "$@"; do
  case "$arg" in
    --help | -h)
      usage
      exit 0
      ;;
  esac
done

main "$@"
