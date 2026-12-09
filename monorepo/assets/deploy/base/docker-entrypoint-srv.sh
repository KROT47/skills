#!/bin/sh -x
set -e -x

/docker-entrypoint-prepare.sh

exec /docker-entrypoint.sh "$@"
