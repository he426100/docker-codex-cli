#!/usr/bin/env bash

set -euo pipefail

IMAGE="${IMAGE:-codex-cli}"
CONTAINER_NAME="${CONTAINER_NAME:-}"
CODEX_APPROVAL_POLICY="${CODEX_APPROVAL_POLICY:-untrusted}"
CODEX_BYPASS_APPROVALS_AND_SANDBOX="${CODEX_BYPASS_APPROVALS_AND_SANDBOX:-0}"
CODEX_INNER_SANDBOX="${CODEX_INNER_SANDBOX:-0}"
CODEX_SANDBOX_MODE="${CODEX_SANDBOX_MODE:-danger-full-access}"
HOME_VOLUME="${HOME_VOLUME:-codex-cli-home}"
MOUNT_SSH_AGENT="${MOUNT_SSH_AGENT:-0}"
WORKSPACE_VOLUME="${WORKSPACE_VOLUME:-codex-cli-workspace}"
NETWORK_MODE="${NETWORK_MODE:-host}"
USE_HOST_PROXY="${USE_HOST_PROXY:-1}"
HOST_HOME_DIR="${HOST_HOME_DIR:-$HOME}"
HOST_CODEX_DIR="${HOST_CODEX_DIR:-$HOST_HOME_DIR/.codex}"
HOST_CODEX_CONFIG_FILE="${HOST_CODEX_CONFIG_FILE:-}"
HOST_CODEX_AUTH_FILE="${HOST_CODEX_AUTH_FILE:-}"
HOST_WORKSPACE_DIR="${HOST_WORKSPACE_DIR:-$HOST_HOME_DIR/git}"
HOST_GITCONFIG_FILE="${HOST_GITCONFIG_FILE:-$HOST_HOME_DIR/.gitconfig}"
HOST_GIT_CREDENTIALS_FILE="${HOST_GIT_CREDENTIALS_FILE:-$HOST_HOME_DIR/.git-credentials}"
CONTAINER_HOME_DIR="${CONTAINER_HOME_DIR:-$HOST_HOME_DIR}"
CONTAINER_GIT_DIR="${CONTAINER_GIT_DIR:-$HOST_WORKSPACE_DIR}"

usage() {
  cat <<'EOF'
用法:
  ./run.sh [--config PATH] [--auth PATH] [--ssh-agent] [--no-proxy] [--codex-sandbox] [--codex-bypass] [--] [容器命令...]
EOF
}

abs_path() {
  if [[ "$1" = /* ]]; then
    printf '%s\n' "$1"
  else
    printf '%s\n' "$(pwd)/$1"
  fi
}

container_args=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --config)
      if [[ $# -lt 2 ]]; then
        echo "缺少 --config 的文件路径" >&2
        exit 1
      fi
      HOST_CODEX_CONFIG_FILE="$(abs_path "$2")"
      shift 2
      ;;
    --auth)
      if [[ $# -lt 2 ]]; then
        echo "缺少 --auth 的文件路径" >&2
        exit 1
      fi
      HOST_CODEX_AUTH_FILE="$(abs_path "$2")"
      shift 2
      ;;
    --codex-sandbox)
      CODEX_INNER_SANDBOX=1
      shift
      ;;
    --ssh-agent)
      MOUNT_SSH_AGENT=1
      shift
      ;;
    --no-proxy)
      USE_HOST_PROXY=0
      shift
      ;;
    --codex-bypass)
      CODEX_BYPASS_APPROVALS_AND_SANDBOX=1
      shift
      ;;
    --help|-h)
      usage
      exit 0
      ;;
    --)
      shift
      container_args+=("$@")
      break
      ;;
    *)
      container_args+=("$1")
      shift
      ;;
  esac
done

if [[ -n "$HOST_CODEX_CONFIG_FILE" ]]; then
  HOST_CODEX_CONFIG_FILE="$(abs_path "$HOST_CODEX_CONFIG_FILE")"
fi

if [[ -n "$HOST_CODEX_AUTH_FILE" ]]; then
  HOST_CODEX_AUTH_FILE="$(abs_path "$HOST_CODEX_AUTH_FILE")"
fi

HOST_CODEX_DIR="$(abs_path "$HOST_CODEX_DIR")"
HOST_WORKSPACE_DIR="$(abs_path "$HOST_WORKSPACE_DIR")"

if [[ "$CONTAINER_HOME_DIR" != /* ]]; then
  echo "CONTAINER_HOME_DIR 必须是绝对路径: $CONTAINER_HOME_DIR" >&2
  exit 1
fi

if [[ "$CONTAINER_GIT_DIR" != /* ]]; then
  echo "CONTAINER_GIT_DIR 必须是绝对路径: $CONTAINER_GIT_DIR" >&2
  exit 1
fi

mkdir -p "$HOST_CODEX_DIR" "$HOST_WORKSPACE_DIR"

docker_args=(
  docker run
  --init
  --rm
  -it
)

if [[ -n "$CONTAINER_NAME" ]]; then
  docker_args+=(
    --name "$CONTAINER_NAME"
  )
fi

if [[ -n "$NETWORK_MODE" ]]; then
  docker_args+=(
    --network "$NETWORK_MODE"
  )
fi

if [[ "$USE_HOST_PROXY" != "0" ]]; then
  proxy_vars=(
    http_proxy
    https_proxy
    all_proxy
    HTTP_PROXY
    HTTPS_PROXY
    ALL_PROXY
    no_proxy
    NO_PROXY
  )

  for proxy_var in "${proxy_vars[@]}"; do
    if [[ -n "${!proxy_var:-}" ]]; then
      docker_args+=(
        -e "$proxy_var=${!proxy_var}"
      )
    fi
  done
fi

docker_args+=(
  -e "CODEX_APPROVAL_POLICY=$CODEX_APPROVAL_POLICY"
  -e "CODEX_BYPASS_APPROVALS_AND_SANDBOX=$CODEX_BYPASS_APPROVALS_AND_SANDBOX"
  -e "CODEX_INNER_SANDBOX=$CODEX_INNER_SANDBOX"
  -e "CODEX_SANDBOX_MODE=$CODEX_SANDBOX_MODE"
  --mount "type=volume,source=$HOME_VOLUME,target=$CONTAINER_HOME_DIR"
  --mount "type=volume,source=$WORKSPACE_VOLUME,target=/workspace"
  --mount "type=bind,source=$HOST_CODEX_DIR,target=$CONTAINER_HOME_DIR/.codex"
  --mount "type=bind,source=$HOST_WORKSPACE_DIR,target=$CONTAINER_GIT_DIR"
  -w "$CONTAINER_GIT_DIR"
)

if [[ -f "$HOST_GITCONFIG_FILE" ]]; then
  docker_args+=(
    --mount "type=bind,source=$HOST_GITCONFIG_FILE,target=$CONTAINER_HOME_DIR/.gitconfig,readonly"
  )
fi

if [[ -f "$HOST_GIT_CREDENTIALS_FILE" ]]; then
  docker_args+=(
    --mount "type=bind,source=$HOST_GIT_CREDENTIALS_FILE,target=$CONTAINER_HOME_DIR/.git-credentials,readonly"
  )
fi

if [[ -n "$HOST_CODEX_CONFIG_FILE" ]]; then
  if [[ ! -f "$HOST_CODEX_CONFIG_FILE" ]]; then
    echo "config.toml 不存在: $HOST_CODEX_CONFIG_FILE" >&2
    exit 1
  fi
  docker_args+=(
    --mount "type=bind,source=$HOST_CODEX_CONFIG_FILE,target=$CONTAINER_HOME_DIR/.codex/config.toml,readonly"
  )
fi

if [[ -n "$HOST_CODEX_AUTH_FILE" ]]; then
  if [[ ! -f "$HOST_CODEX_AUTH_FILE" ]]; then
    echo "auth.json 不存在: $HOST_CODEX_AUTH_FILE" >&2
    exit 1
  fi
  docker_args+=(
    --mount "type=bind,source=$HOST_CODEX_AUTH_FILE,target=$CONTAINER_HOME_DIR/.codex/auth.json,readonly"
  )
fi

if [[ "$MOUNT_SSH_AGENT" = "1" && -n "${SSH_AUTH_SOCK:-}" && -S "${SSH_AUTH_SOCK:-}" ]]; then
  docker_args+=(
    -e "SSH_AUTH_SOCK=/ssh-agent"
    --mount "type=bind,source=$SSH_AUTH_SOCK,target=/ssh-agent"
  )
fi

docker_args+=(
  "$IMAGE"
)

exec "${docker_args[@]}" "${container_args[@]}"
