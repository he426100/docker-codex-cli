#!/usr/bin/env sh

set -eu

mkdir -p "$HOME" "/workspace"

exec "$@"
