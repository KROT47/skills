#!/bin/bash
# Initialize a monorepo layout from the monorepo skill.
# Create directories, copy the assets tree without overwriting existing files, and add local env copies.
# Write MONOREPO_INIT=true beside this script. Print a completion line, or a skip line when that value is already true.
# Pass --force to run setup again when that value is already true.
# Run from the monorepo root
#   <monorepo-skill>/scripts/monorepo_setup.sh
#   <monorepo-skill>/scripts/monorepo_setup.sh --yes
#   <monorepo-skill>/scripts/monorepo_setup.sh --force

set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Configuration: state file beside this script.
init_name=".monorepo-init"
init_file="${script_dir}/${init_name}"

# Configuration: bundled tree, relative to this skill directory.
# Its contents are copied to the monorepo root and keep the same relative paths.
assets_rel="assets"

# Configuration: directories created in the monorepo root.
root_directories=(
  apps
  services
  deploy
)

# Configuration: local-env lines added to .gitignore.
gitignore_entries=(
  "# local env files"
  ".env.local"
  ".env.local*"
  ".env.*.local"
)

# Configuration: suffix appended to each tracked env template to form its local copy.
local_env_suffix=".local"

assets=""
target=""
assume_yes=0
force=0

die() {
  printf '%s\n' "$1" >&2
  exit 1
}

trim() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "$value"
}

usage() {
  cat <<EOF
Initialize a monorepo once.

Create the root directories.
Copy this skill's ${assets_rel} tree into the monorepo, keeping the same relative paths, without overwriting existing files.
Create each local env file from its tracked counterpart when that local file is missing.
Add local env entries to .gitignore.
When setup finishes, write MONOREPO_INIT=true next to this script.
A later run skips setup while that value is true.
Pass --force to run setup again. Existing files stay unchanged.

Usage:
  monorepo_setup.sh [--yes] [--force] [<monorepo-root>]

Options:
  --yes    Proceed without a confirmation prompt
  --force  Run setup even when MONOREPO_INIT=true
  --help   Show this help and exit

Defaults:
  monorepo-root  Current working directory

State file:
  <directory of this script>/${init_name}

Run from the monorepo root:
  <monorepo-skill>/scripts/monorepo_setup.sh
  <monorepo-skill>/scripts/monorepo_setup.sh --yes
  <monorepo-skill>/scripts/monorepo_setup.sh --force
EOF
}

parse_args() {
  local arg
  for arg in "$@"; do
    if [[ "$arg" == "--help" || "$arg" == "-h" ]]; then
      usage
      exit 0
    fi
  done

  while [[ $# -gt 0 ]]; do
    arg="$1"
    case "$arg" in
      --yes)
        assume_yes=1
        ;;
      --force)
        force=1
        ;;
      --)
        shift
        if [[ $# -gt 1 ]]; then
          die "Unexpected argument: $2"
        fi
        if [[ $# -eq 1 ]]; then
          target="$1"
        fi
        break
        ;;
      -*)
        die "Unknown option: $arg"
        ;;
      *)
        if [[ -n "$target" ]]; then
          die "Unexpected argument: $arg"
        fi
        target="$arg"
        ;;
    esac
    shift
  done

  if [[ -z "$target" ]]; then
    target="$(pwd)"
  fi
  if [[ ! -d "$target" ]]; then
    die "Monorepo root is not a directory: $target"
  fi
  target="$(cd "$target" && pwd)"
}

monorepo_init_is_true() {
  local line
  [[ -f "$init_file" ]] || return 1
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%$'\r'}"
    line="$(trim "$line")"
    if [[ "$line" == "MONOREPO_INIT=true" ]]; then
      return 0
    fi
  done < "$init_file"
  return 1
}

confirm_plan() {
  cat >&2 <<EOF
Target: ${target}
Planned actions:
  Create root directories
  Copy the assets tree without overwriting existing files
  Create local env files from their tracked counterparts when those local files are missing
  Add local env entries to .gitignore
  Set MONOREPO_INIT=true in ${init_file}
Type 'yes' to confirm:
EOF
  if [[ "$assume_yes" -eq 1 ]]; then
    return 0
  fi
  local input
  if ! IFS= read -r input; then
    die "Confirmation required. Pass --yes to proceed."
  fi
  if [[ "$input" != "yes" ]]; then
    die "Aborted"
  fi
}

resolve_assets() {
  local assets_dir
  assets_dir="$(cd "${script_dir}/.." && pwd)/${assets_rel}"
  if [[ ! -d "$assets_dir" ]]; then
    die "Assets directory not found: $assets_dir"
  fi
  assets="$(cd "$assets_dir" && pwd -P)"
}

create_root_directories() {
  local dir
  for dir in "${root_directories[@]}"; do
    mkdir -p "${target}/${dir}"
  done
}

copy_tree_without_overwrite() {
  local source_dir="$1"
  local dest_dir="$2"
  local source_path relative dest_path
  mkdir -p "$dest_dir"
  while IFS= read -r -d '' source_path; do
    relative="${source_path#"${source_dir}/"}"
    dest_path="${dest_dir}/${relative}"
    if [[ -d "$dest_path" ]]; then
      die "Cannot copy a file onto a directory: $dest_path"
    fi
    if [[ -e "$dest_path" ]]; then
      continue
    fi
    mkdir -p "$(dirname "$dest_path")"
    cp -p "$source_path" "$dest_path"
  done < <(find "$source_dir" -type f -print0)
}

copy_file_if_missing() {
  local source="$1"
  local dest="$2"
  if [[ -d "$dest" ]]; then
    die "Expected a file but found a directory: $dest"
  fi
  if [[ -e "$dest" ]]; then
    return 0
  fi
  if [[ ! -f "$source" ]]; then
    die "Tracked env template not found: $source"
  fi
  mkdir -p "$(dirname "$dest")"
  cp -p "$source" "$dest"
}

create_local_env_files() {
  local template
  if [[ -f "${target}/.env.docker" ]]; then
    copy_file_if_missing "${target}/.env.docker" "${target}/.env.docker${local_env_suffix}"
  fi
  if [[ ! -d "${target}/deploy" ]]; then
    return 0
  fi
  while IFS= read -r -d '' template; do
    copy_file_if_missing "$template" "${template}${local_env_suffix}"
  done < <(find "${target}/deploy" -type f \( -name '.env.docker' -o -name '.env.docker.*' \) ! -name '*.local' -print0)
}

ensure_trailing_newline() {
  local file="$1"
  local last
  [[ -s "$file" ]] || return 0
  last="$(tail -c 1 "$file" | od -An -tu1 | tr -d '[:space:]')"
  if [[ "$last" != "10" ]]; then
    printf '\n' >> "$file"
  fi
}

append_gitignore_line() {
  local file="$1"
  local line="$2"
  if grep -Fxq -- "$line" "$file"; then
    return 0
  fi
  ensure_trailing_newline "$file"
  printf '%s\n' "$line" >> "$file"
}

add_gitignore_entries() {
  local file="${target}/.gitignore"
  local entry
  if [[ -d "$file" ]]; then
    die "Expected a file but found a directory: $file"
  fi
  if [[ ! -e "$file" ]]; then
    printf '%s\n' "${gitignore_entries[@]}" > "$file"
    return 0
  fi
  for entry in "${gitignore_entries[@]}"; do
    append_gitignore_line "$file" "$entry"
  done
}

write_init_flag() {
  printf 'MONOREPO_INIT=true\n' > "$init_file"
}

main() {
  parse_args "$@"
  if [[ "$force" -eq 0 ]] && monorepo_init_is_true; then
    printf 'Setup skipped: monorepo is already initialized; pass --force to run setup again\n'
    exit 0
  fi
  resolve_assets
  confirm_plan
  create_root_directories
  copy_tree_without_overwrite "$assets" "$target"
  create_local_env_files
  add_gitignore_entries
  write_init_flag
  printf 'Monorepo setup complete: %s\n' "$target"
}

main "$@"
