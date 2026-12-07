#!/bin/bash
# Create a Wikindie page in a checkout or task worktree.
# Write a Markdown file under --parent-dir. Store --name as UPPER_SNAKE_CASE.md, with a new id and a title.
# A new directory inside wiki gets its _Index.md from a recursive run of this command. The wiki directory itself does not.
# Print the created file path.
# Run from the checkout or task worktree that contains wiki/
#   <wikindie-pages>/scripts/new_page.sh --parent-dir wiki/Guide --name Notes.md
#   <wikindie-pages>/scripts/new_page.sh --parent-dir wiki --name "My Notes"
#   <wikindie-pages>/scripts/new_page.sh --parent-dir wiki/Guide --name _Index

set -euo pipefail

# cd must not print a CDPATH match into the index title.
unset CDPATH

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
script_path="${script_dir}/$(basename "${BASH_SOURCE[0]}")"

usage() {
  cat <<'EOF'
Create a Wikindie page.

Write one Markdown file under the parent directory. The file's frontmatter
contains a new id and a title. Print the created file path.
Paths are relative to the current working directory. A missing parent
directory is created. Each new directory inside wiki gets an _Index.md page
from a recursive run of this command. The wiki root does not.

Usage:
  new_page.sh --parent-dir <dir> --name <filename>

Options:
  --parent-dir <dir>  Directory that will contain the page. Created when missing
  --name <filename>   Page name. Stored as UPPER_SNAKE_CASE.md. .md is optional
  --help              Show this help and exit

Defaults:
  id     pg_ plus 32 lowercase hex digits, from uuidgen
  file   UPPER_SNAKE_CASE.md. "My Notes" becomes MY_NOTES.md. _Index.md stays _Index.md
  title  File name without .md, underscores replaced by spaces. For _Index.md, the parent directory's name
  index  A new directory inside wiki gets _Index.md from this command. The wiki root does not

Requires uuidgen. Does not replace an existing file.

Examples:
  new_page.sh --parent-dir wiki/Guide --name Notes.md
  new_page.sh --parent-dir wiki --name "My Notes"
  new_page.sh --parent-dir wiki/Guide --name _Index
EOF
}

die() {
  echo "error: $*" >&2
  exit 1
}

yaml_double_quoted() {
  local value="$1"
  value="${value//\\/\\\\}"
  value="${value//\"/\\\"}"
  printf '"%s"' "$value"
}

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

generate_page_id() {
  local raw hex

  if ! raw="$(uuidgen)"; then
    die "uuidgen is required to create a page id. Install uuidgen, then run the command again."
  fi

  hex="$(printf '%s' "$raw" | tr '[:upper:]' '[:lower:]' | tr -d '-')"
  if [[ ! "$hex" =~ ^[a-f0-9]{32}$ ]]; then
    die "uuidgen returned an invalid id. Run the command again."
  fi

  printf 'pg_%s\n' "$hex"
}

write_page() {
  local dest="$1"
  local page_id="$2"
  local title="$3"
  local quoted

  quoted="$(yaml_double_quoted "$title")"
  set -o noclobber
  if ! {
    printf '%s\n' "---"
    printf 'id: %s\n' "$page_id"
    printf 'title: %s\n' "$quoted"
    printf '%s\n' "---"
    printf '\n'
    printf '# %s\n' "$title"
  } >"$dest"; then
    if [[ -e "$dest" || -L "$dest" ]]; then
      die "page already exists: $dest. Choose another --name or move the existing page."
    fi
    die "cannot create $dest. Check that the parent directory is writable, then run the command again."
  fi
}

is_nested_in_wiki() {
  local dir="$1"
  local cursor next base

  cursor="$(dirname -- "$dir")"
  while [[ "$cursor" != "." && "$cursor" != "/" ]]; do
    base="$(basename -- "$cursor")"
    if [[ "$base" == "wiki" ]]; then
      return 0
    fi
    next="$(dirname -- "$cursor")"
    if [[ "$next" == "$cursor" ]]; then
      return 1
    fi
    cursor="$next"
  done
  return 1
}

ensure_parent_dir() {
  local dir="${1%/}"
  local requested_parent="$2"
  local page_filename="$3"
  local ancestor

  if [[ -z "$dir" ]]; then
    die "parent directory is not a directory: $1. Pass a directory with --parent-dir."
  fi
  if [[ -d "$dir" ]]; then
    return 0
  fi
  if [[ -e "$dir" || -L "$dir" ]]; then
    die "parent directory is not a directory: $dir. Pass a directory with --parent-dir."
  fi

  ancestor="$(dirname -- "$dir")"
  if [[ "$ancestor" != "$dir" && "$ancestor" != "." && "$ancestor" != "/" ]]; then
    ensure_parent_dir "$ancestor" "$requested_parent" "$page_filename"
  fi
  if ! mkdir -- "$dir"; then
    die "cannot create $dir. Check the path, then run the command again."
  fi

  # This invocation writes its own index. Every other new nested directory
  # gets one from a separate run of the same command.
  if is_nested_in_wiki "$dir" && [[ "$page_filename" != "_Index.md" || "$dir" != "$requested_parent" ]]; then
    if ! "$script_path" --parent-dir "$dir" --name _Index >/dev/null; then
      exit 1
    fi
  fi
}

page_title() {
  local parent="$1"
  local filename="$2"
  local resolved stem

  # Index page paths drop /_Index, so the title is the parent directory name.
  if [[ "$filename" == "_Index.md" ]]; then
    if ! resolved="$(cd -- "$parent" && pwd -L)"; then
      die "parent directory does not exist: $parent. Create it, then run the command again."
    fi
    basename -- "$resolved"
    return
  fi

  stem="${filename%.md}"
  printf '%s\n' "${stem//_/ }"
}

main() {
  local parent_dir=""
  local name=""
  local filename=""
  local dest=""
  local title=""
  local page_id=""
  local missing=0

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --parent-dir)
        if [[ $# -lt 2 ]]; then
          die "--parent-dir requires a directory. Pass the directory that will contain the page."
        fi
        if [[ "$2" == --* ]]; then
          die "--parent-dir requires a directory. Pass the directory that will contain the page."
        fi
        if [[ -n "$parent_dir" ]]; then
          die "--parent-dir was given more than once. Pass it once."
        fi
        parent_dir="$2"
        shift 2
        ;;
      --name)
        if [[ $# -lt 2 ]]; then
          die "--name requires a file name. Pass the page file name."
        fi
        if [[ "$2" == --* ]]; then
          die "--name requires a file name. Pass the page file name."
        fi
        if [[ -n "$name" ]]; then
          die "--name was given more than once. Pass it once."
        fi
        name="$2"
        shift 2
        ;;
      --)
        die "unknown argument: $1. Run with --help for usage."
        ;;
      -*)
        die "unknown option: $1. Run with --help for usage."
        ;;
      *)
        die "unknown argument: $1. Run with --help for usage."
        ;;
    esac
  done

  if [[ -z "$parent_dir" ]]; then
    echo "error: --parent-dir is required. Pass the directory that will contain the page." >&2
    missing=1
  fi
  if [[ -z "$name" ]]; then
    echo "error: --name is required. Pass the page file name." >&2
    missing=1
  fi
  if [[ "$missing" -ne 0 ]]; then
    exit 1
  fi

  if ! filename="$(normalize_filename "$name")"; then
    exit 1
  fi
  if ! command -v uuidgen >/dev/null 2>&1; then
    die "uuidgen is required to create a page id. Install uuidgen, then run the command again."
  fi
  parent_dir="${parent_dir%/}"
  ensure_parent_dir "$parent_dir" "$parent_dir" "$filename"
  dest="${parent_dir}/${filename}"
  if [[ -e "$dest" || -L "$dest" ]]; then
    die "page already exists: $dest. Choose another --name or move the existing page."
  fi

  if ! title="$(page_title "$parent_dir" "$filename")"; then
    exit 1
  fi
  if ! page_id="$(generate_page_id)"; then
    exit 1
  fi
  write_page "$dest" "$page_id" "$title"
  printf '%s\n' "$dest"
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
