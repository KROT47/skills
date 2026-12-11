#!/bin/bash

# Colored logs for repository scripts.
# Source this file, then call print_log or print_module_log.
# A message is printed when it is at least as severe as the active level.
# --silent selects the error level: errors are printed, and less severe messages are not.
#
# Levels, from most verbose to least: debug, info, success, warning, error, quiet.
#
# Run from the repository root:
#   . ./scripts/utils/_print_log.sh
#   print_log info "Ready"
#   print_log error "Failed"
#
# The sourcing script's arguments select the level. The last matching flag wins.
#   --silent
#   --verbose
#   --log-level debug|info|success|warning|error|quiet
#   --log-level=error

# Severity rank. Quiet is a threshold above every message, so nothing is printed.
log_level_rank() {
  case "$1" in
  debug) echo 10 ;;
  info) echo 20 ;;
  success | special) echo 30 ;;
  warning | warn) echo 40 ;;
  error) echo 50 ;;
  quiet | none) echo 100 ;;
  *) echo "" ;;
  esac
}

# Unknown message types follow info: visible during normal runs, hidden when quieter.
log_enabled() {
  local message_rank active_rank

  message_rank=$(log_level_rank "$1")
  if [ -z "$message_rank" ]; then
    message_rank=$(log_level_rank info)
  fi

  active_rank=$(log_level_rank "${LOG_LEVEL:-info}")
  if [ -z "$active_rank" ]; then
    active_rank=$(log_level_rank info)
  fi

  [ "$message_rank" -ge "$active_rank" ]
}

# Read level flags from this process. Flags win over a level inherited from
# the parent, so child scripts that source this file keep the parent's level
# unless they pass a flag of their own.
apply_log_level_from_args() {
  local arg selected=""

  while [ $# -gt 0 ]; do
    arg="$1"
    case "$arg" in
    --verbose)
      selected=debug
      ;;
    --silent)
      selected=error
      ;;
    --log-level)
      shift
      # A missing value, or another flag in the value's place, is not a level.
      if [ $# -eq 0 ] || [ "${1#-}" != "$1" ]; then
        echo "Missing value for --log-level. Expected debug, info, success, warning, error, or quiet." >&2
        exit 1
      fi
      selected="$1"
      ;;
    --log-level=*)
      selected="${arg#--log-level=}"
      ;;
    esac
    shift
  done

  if [ -n "$selected" ]; then
    LOG_LEVEL="$selected"
  elif [ -z "${LOG_LEVEL:-}" ]; then
    LOG_LEVEL=info
  fi

  case "$LOG_LEVEL" in
  warn) LOG_LEVEL=warning ;;
  silent) LOG_LEVEL=error ;;
  none) LOG_LEVEL=quiet ;;
  esac

  case "$LOG_LEVEL" in
  debug | info | success | special | warning | error | quiet) ;;
  *)
    echo "Invalid log level: '$LOG_LEVEL'. Expected debug, info, success, warning, error, or quiet." >&2
    exit 1
    ;;
  esac

  if [ "$LOG_LEVEL" = debug ]; then
    VERBOSE=true
  else
    VERBOSE=false
  fi

  export LOG_LEVEL VERBOSE
}

apply_log_level_from_args "$@"

color_text() {
  local color=$1
  shift

  local color_code
  case "$color" in
  red) color_code="31" ;;
  green) color_code="32" ;;
  yellow) color_code="33" ;;
  blue) color_code="34" ;;
  magenta) color_code="35" ;;
  cyan) color_code="36" ;;
  white) color_code="97" ;;
  *) color_code="0" ;; # Default (no color)
  esac

  echo -e "\033[0;${color_code}m$@\033[0m"
}

print_debug() {
  log_enabled debug || return 0
  echo "$(color_text cyan "$@")"
}

print_info() {
  log_enabled info || return 0
  echo "$(color_text blue "$@")"
}

print_error() {
  log_enabled error || return 0
  echo "$(color_text red "$@")"
}

print_success() {
  log_enabled success || return 0
  echo "$(color_text green "$@")"
}

print_warning() {
  log_enabled warning || return 0
  echo "$(color_text yellow "$@")"
}

print_special() {
  log_enabled special || return 0
  echo "$(color_text magenta "$@")"
}

error_exit() {
  log error "$1"
  exit 1
}

# Prints a log message with the specified type
# Usage:
# print_log "success" Some message
function print_log() {
  local log_type="$1"
  shift
  local log_message="$*"

  if ! log_enabled "$log_type"; then
    return 0
  fi

  local msg

  if [ "$log_type" = "info" ]; then
    msg="$(print_info "$log_message")"
  elif [ "$log_type" = "debug" ]; then
    msg="$(print_debug "$log_message")"
  elif [ "$log_type" = "success" ]; then
    msg="$(print_success "$log_message")"
  elif [ "$log_type" = "warning" ]; then
    msg="$(print_warning "$log_message")"
  elif [ "$log_type" = "error" ]; then
    msg="$(print_error "$log_message")"
  else
    msg="Unknown log type: '$log_type'"
  fi

  echo "$msg"
}

# Prints a log message with a module name as prefix
# Usage:
# print_module_log "Module name" "success" Some message
function print_module_log() {
  local module_name="$1"
  shift
  local log_type="$1"
  shift
  local log_message="$@"

  case "$log_type" in
  success)
    log_message="🎉 Success: $log_message"
    ;;
  warning)
    log_message="⚠️ Warning: $log_message"
    ;;
  error)
    log_message="🚨 Error: $log_message"
    ;;
  special)
    log_message="✨ Special: $log_message"
    ;;
  esac

  local msg="$(print_log "$log_type" "$log_message")"

  # if empty message, return
  [ -z "$msg" ] && return

  echo -e "$module_name:" "$msg"
}

# Examples
# echo "$(print_debug "Debug: This is a debug message.")"
# echo "$(print_info "Info: This is an info message.")"
# echo "$(print_success "Success! Deployment promoted.")"
# echo "$(print_warning "Warning: Running in dry-run mode.")"
# echo "$(print_error "Error: Something went wrong.")"
# echo "$(print_special "Special: This is a special message.")"
