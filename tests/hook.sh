#!/usr/bin/env bash
# Init-hook stage: reads the install hook from OUT/descriptor.json and runs tests/hook-checks.sh inside the agent image
# composed with the host platform's overlay. Reads only OUT, written by tests/build.sh; see tests/lib.sh.
#
# OUT          required; a built artifact
# AGENT_IMAGE  default: the pinned docker.io/sbx/claude
STAGE=hook
# shellcheck source=tests/lib.sh
. "$(dirname "$0")/lib.sh"

require_artifact
overlay=$(host_overlay)

hook=$(jq -c '[.capabilities[] | select(.type == "com.docker.sandbox/lifecycle@1") | .config.install[]] | .[0]' \
  "$OUT/descriptor.json")
[ "$hook" != null ] || fail "descriptor has no install hook"
user=$(jq -r '.user' <<<"$hook")
cmd=$(jq -r '.command | if type == "array" then error("argv hooks not handled") else . end' <<<"$hook")
[ "$(jq -r '.env | sort | join(",")' <<<"$hook")" = "OPENSPEC_TELEMETRY,WORKSPACE_DIR" ] \
  || fail "hook env is not [WORKSPACE_DIR, OPENSPEC_TELEMETRY]: $hook"

compose "$AGENT_IMAGE" "$TAG:hook" "$overlay"
path=$(docker image inspect "$TAG:hook" --format '{{range .Config.Env}}{{println .}}{{end}}' | sed -n 's/^PATH=//p')

docker run --rm -i --network none -u 0 --entrypoint bash \
  -e HOOK_USER="$user" -e HOOK_CMD="$cmd" -e HOOK_PATH="$path" "$TAG:hook" -s <"$ROOT/tests/hook-checks.sh"
