#!/bin/bash

cd "$(dirname "${BASH_SOURCE[0]}")"

. ./_init_globals.sh

. $SCRIPT_UTILS_DIR/_print_log.sh

# if $MODULE_NAME not set then throw
if [ -z "$MODULE_NAME" ]; then
  print_log "error" Error: MODULE_NAME not set!
  exit 1
fi

log() {
  local log_type="$1"
  shift
  local log_message="$@"

  print_module_log "$MODULE_NAME" "$log_type" "$log_message"
}

# Drops logger flags from the given arguments.
# The original "$@" is left unchanged so _print_log.sh can still read those flags.
# Remaining arguments are stored in ARGS_WITHOUT_LOG_FLAGS.
#   args_without_log_flags --silent --log-level error APP_ENV
#   printf '%s\n' "${ARGS_WITHOUT_LOG_FLAGS[@]}"
args_without_log_flags() {
  ARGS_WITHOUT_LOG_FLAGS=()

  while [ $# -gt 0 ]; do
    case "$1" in
    --silent | --verbose)
      shift
      ;;
    --log-level)
      shift
      if [ $# -gt 0 ]; then
        shift
      fi
      ;;
    --log-level=*)
      shift
      ;;
    *)
      ARGS_WITHOUT_LOG_FLAGS+=("$1")
      shift
      ;;
    esac
  done
}
