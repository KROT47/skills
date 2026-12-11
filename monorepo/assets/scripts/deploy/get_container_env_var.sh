#!/bin/bash

# Prints the value of an environment variable inside the deploy-helper container
# Usage: get_container_env_var.sh VAR_NAME

set -euo pipefail

MODULE_NAME="getContainerEnvVar"

# Silent by default. A log flag on the command line still overrides this.
LOG_LEVEL=silent

### ------------- PREPARING START ------------- ###
cd "$(dirname "${BASH_SOURCE[0]}")"

. ./utils/_deploy_common.sh
### ------------- PREPARING END ------------- ###

# Keep status messages on stderr so stdout contains only the variable value.
log() {
    local log_type="$1"
    shift
    print_module_log "$MODULE_NAME" "$log_type" "$@" >&2
}

main() {
    args_without_log_flags "$@"

    if [ "${#ARGS_WITHOUT_LOG_FLAGS[@]}" -ne 1 ]; then
        error_exit "Usage: $(basename "$0") VAR_NAME"
    fi

    local var_name="${ARGS_WITHOUT_LOG_FLAGS[0]}"

    prepare_deploy_helper

    if ! run_in_deploy_helper_cmd -T printenv "$var_name"; then
        error_exit "Environment variable '$var_name' is not set in the container"
    fi
}

main "$@"
