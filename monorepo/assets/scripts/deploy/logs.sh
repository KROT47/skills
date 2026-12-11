#!/bin/bash

set -euo pipefail

MODULE_NAME="dockerLogs"

### ------------- PREPARING START ------------- ###
cd "$(dirname "${BASH_SOURCE[0]}")"

. ./utils/_deploy_common.sh
### ------------- PREPARING END ------------- ###

"$DOCKER_COMPOSE_SCRIPT" logs -f "$@"
