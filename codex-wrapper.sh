#!/usr/bin/env sh

set -eu

if [ "${CODEX_INNER_SANDBOX:-0}" = "1" ]; then
  exec /usr/local/bin/codex-real "$@"
fi

if [ "${CODEX_BYPASS_APPROVALS_AND_SANDBOX:-0}" = "1" ]; then
  exec /usr/local/bin/codex-real --dangerously-bypass-approvals-and-sandbox "$@"
fi

exec /usr/local/bin/codex-real \
  --sandbox "${CODEX_SANDBOX_MODE:-danger-full-access}" \
  --ask-for-approval "${CODEX_APPROVAL_POLICY:-untrusted}" \
  "$@"
