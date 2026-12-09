#!/bin/sh

set -e

echo "$1" | grep -q -e '^-' -e '\.js$' && set -- node "$@"

if [ "$1" = 'node' ]; then
  shift
  set -- /usr/bin/node "$@"

  # Drop root privileges, allow the container to be started with --user.
  [ "$(id -u)" = '0' ] && set -- su-exec nobody "$@"
fi

exec "$@"
