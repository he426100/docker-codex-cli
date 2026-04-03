#!/usr/bin/env bash

set -euo pipefail

IMAGE="${IMAGE:-codex-cli}"
DOCKERFILE="${DOCKERFILE:-Dockerfile}"
DOCKER_MIRROR="${DOCKER_MIRROR:-docker.io}"
CODEX_VERSION="${CODEX_VERSION:-latest}"
BUILD_PROXY="${BUILD_PROXY:-http://172.17.0.1:7897}"
USE_PROXY="${USE_PROXY:-1}"
CONTAINER_USER="${CONTAINER_USER:-$(id -un)}"
CONTAINER_GROUP="${CONTAINER_GROUP:-$(id -gn)}"
CONTAINER_UID="${CONTAINER_UID:-$(id -u)}"
CONTAINER_GID="${CONTAINER_GID:-$(id -g)}"
CONTAINER_HOME_DIR="${CONTAINER_HOME_DIR:-$HOME}"

docker_args=(
  docker build
  -f "$DOCKERFILE"
  --build-arg "DOCKER_MIRROR=$DOCKER_MIRROR"
  --build-arg "CODEX_VERSION=$CODEX_VERSION"
  --build-arg "CONTAINER_USER=$CONTAINER_USER"
  --build-arg "CONTAINER_GROUP=$CONTAINER_GROUP"
  --build-arg "CONTAINER_UID=$CONTAINER_UID"
  --build-arg "CONTAINER_GID=$CONTAINER_GID"
  --build-arg "CONTAINER_HOME_DIR=$CONTAINER_HOME_DIR"
  -t "$IMAGE"
)

if [[ "$USE_PROXY" != "0" && -n "$BUILD_PROXY" ]]; then
  docker_args+=(
    --build-arg "http_proxy=$BUILD_PROXY"
    --build-arg "https_proxy=$BUILD_PROXY"
    --build-arg "all_proxy=$BUILD_PROXY"
  )
fi

exec "${docker_args[@]}" "$@" .
