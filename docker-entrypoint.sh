#!/usr/bin/env sh

set -eu

TARGET_UID="${LOCAL_UID:-1000}"
TARGET_GID="${LOCAL_GID:-1000}"
TARGET_USER="${LOCAL_USER:-codex}"
TARGET_GROUP="${LOCAL_GROUP:-$TARGET_USER}"
TARGET_HOME="${LOCAL_HOME:-/home/$TARGET_USER}"
TARGET_GIT_DIR="${LOCAL_GIT_DIR:-$TARGET_HOME/git}"

if grep -q '^codex:' /etc/group; then
  sed -i "s|^codex:[^:]*:[^:]*:.*$|$TARGET_GROUP:x:$TARGET_GID:|" /etc/group
elif ! grep -q "^${TARGET_GROUP}:" /etc/group; then
  printf '%s:x:%s:\n' "$TARGET_GROUP" "$TARGET_GID" >> /etc/group
fi

if grep -q '^codex:' /etc/passwd; then
  sed -i "s|^codex:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*$|$TARGET_USER:x:$TARGET_UID:$TARGET_GID::$TARGET_HOME:/bin/sh|" /etc/passwd
elif ! grep -q "^${TARGET_USER}:" /etc/passwd; then
  printf '%s:x:%s:%s::%s:/bin/sh\n' "$TARGET_USER" "$TARGET_UID" "$TARGET_GID" "$TARGET_HOME" >> /etc/passwd
fi

mkdir -p "$TARGET_HOME" "$TARGET_GIT_DIR" "/workspace"
chown "$TARGET_UID:$TARGET_GID" "$TARGET_HOME" "/workspace" 2>/dev/null || true

export HOME="$TARGET_HOME"
export LOGNAME="$TARGET_USER"
export USER="$TARGET_USER"

exec su-exec "$TARGET_UID:$TARGET_GID" "$@"
