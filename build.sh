#!/usr/bin/env bash

set -euo pipefail

IMAGE="${IMAGE:-codex-cli}"
DOCKERFILE="${DOCKERFILE:-Dockerfile}"
DOCKER_MIRROR="${DOCKER_MIRROR:-docker.io}"
CODEX_VERSION="${CODEX_VERSION:-latest}"
BUILD_PROXY="${BUILD_PROXY:-http://172.17.0.1:7897}"
USE_PROXY="${USE_PROXY:-1}"

docker_args=(
  docker build
  -f "$DOCKERFILE"
  --build-arg "DOCKER_MIRROR=$DOCKER_MIRROR"
  --build-arg "CODEX_VERSION=$CODEX_VERSION"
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
