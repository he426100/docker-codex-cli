#!/usr/bin/env sh

set -eu

TARGET_UID="${LOCAL_UID:-1000}"
TARGET_GID="${LOCAL_GID:-1000}"

mkdir -p "/home/codex" "/workspace"
chown "$TARGET_UID:$TARGET_GID" "/home/codex" "/workspace" 2>/dev/null || true

export HOME="/home/codex"
export LOGNAME="codex"
export USER="codex"

exec su-exec "$TARGET_UID:$TARGET_GID" "$@"
