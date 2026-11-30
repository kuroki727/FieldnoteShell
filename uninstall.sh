#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "$(realpath -- "$0")")" && pwd)
exec "$root/rollback.sh" "$@"
