#!/bin/bash

# Rebuild images and recreate containers via compose.sh
# Usage: ./scripts/deploy/recreate.sh [docker compose up args...]

set -euo pipefail

MODULE_NAME="dockerRecreate"

### ------------- PREPARING START ------------- ###
cd "$(dirname "${BASH_SOURCE[0]}")"

. ./utils/_deploy_common.sh
### ------------- PREPARING END ------------- ###

"$DOCKER_COMPOSE_SCRIPT" up -d --force-recreate --build "$@"
