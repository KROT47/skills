#!/bin/bash

# ZAKAZOOM deploy-helper lifecycle helpers
# Starts deploy-helper on demand and stops it only if this script started it.

DEPLOY_HELPER_SERVICE="deploy-helper"
DEPLOY_HELPER_STARTED_BY_US=false

# Starts deploy-helper if it is not already running.
# Sets DEPLOY_HELPER_STARTED_BY_US=true only when this call starts the service.
ensure_deploy_helper_running() {
    DEPLOY_HELPER_STARTED_BY_US=false

    if ! is_service_running "$DEPLOY_HELPER_SERVICE"; then
        DEPLOY_HELPER_STARTED_BY_US=true
    fi

    ensure_service_running "$DEPLOY_HELPER_SERVICE"
}

# Stops deploy-helper only if ensure_deploy_helper_running started it in this process.
stop_deploy_helper_if_started_by_us() {
    if [ "${DEPLOY_HELPER_STARTED_BY_US:-false}" != "true" ]; then
        return 0
    fi

    log info "🛑 Stopping ${DEPLOY_HELPER_SERVICE} (started by this script)..."
    if "$DOCKER_COMPOSE_SCRIPT" stop "$DEPLOY_HELPER_SERVICE"; then
        log success "${DEPLOY_HELPER_SERVICE} stopped"
    else
        log warning "Failed to stop ${DEPLOY_HELPER_SERVICE}"
    fi

    DEPLOY_HELPER_STARTED_BY_US=false
}

# Installs EXIT trap and ensures deploy-helper is running.
# Stops it on exit only if this process started it.
prepare_deploy_helper() {
    trap 'stop_deploy_helper_if_started_by_us' EXIT
    ensure_deploy_helper_running
}

# Executes a command inside the deploy-helper container.
# Caller is responsible for prepare_deploy_helper / ensure lifecycle.
# Usage: run_in_deploy_helper_cmd [exec flags...] [--] <command> [args...]
# Leading flags are passed to docker compose exec; use -- if the command itself starts with -.
run_in_deploy_helper_cmd() {
    local exec_flags=()
    while [ $# -gt 0 ]; do
        case "$1" in
        --)
            shift
            break
            ;;
        -e | --env | -u | --user | -w | --workdir | --index)
            if [ $# -lt 2 ]; then
                log error "run_in_deploy_helper_cmd: $1 requires a value"
                return 1
            fi
            exec_flags+=("$1" "$2")
            shift 2
            ;;
        -*)
            exec_flags+=("$1")
            shift
            ;;
        *)
            break
            ;;
        esac
    done

    if [ $# -eq 0 ]; then
        log error "run_in_deploy_helper_cmd requires a command"
        return 1
    fi

    log info "Executing in ${DEPLOY_HELPER_SERVICE}: $*"
    "$DOCKER_COMPOSE_SCRIPT" exec ${exec_flags[@]+"${exec_flags[@]}"} "$DEPLOY_HELPER_SERVICE" "$@"
}
