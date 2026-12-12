#!/usr/bin/env bash
# Content stage: places the host platform's overlay from OUT over an agent image and over Alpine, and runs the CLI
# there without network. Reads only OUT, written by tests/build.sh; see tests/lib.sh.
#
# OUT          required; a built artifact
# AGENT_IMAGE  default: the pinned docker.io/sbx/claude
STAGE=content
# shellcheck source=tests/lib.sh
. "$(dirname "$0")/lib.sh"

require_artifact
overlay=$(host_overlay)
platform=$(host_platform)
VERSION=$(cat "$OUT/version")

env_args=()
while IFS= read -r line; do env_args+=(-e "$line"); done <"$OUT/kit-$(slug "$platform").env"

check_on() { # <base image> <tag>
  local out before after
  compose "$1" "$2" "$overlay"
  # shellcheck disable=SC2016 # expanded inside the container
  local probe='echo "os=$(. /etc/os-release && echo "$ID")"; echo "node=$(command -v node || true) $(node --version 2>/dev/null || true)"'
  before=$(docker run --rm --network none -u 1000 --entrypoint sh "$1" -c "$probe")
  out=$(docker run --rm --network none -u 1000 "${env_args[@]}" --entrypoint sh "$2" \
    -c "$probe; echo \"version=\$(openspec --version)\"; echo \"telemetry=\$OPENSPEC_TELEMETRY\"")
  after=$(grep -E '^(os|node)=' <<<"$out")
  grep -qx "version=$VERSION" <<<"$out" || fail "openspec --version on $1: $out"
  grep -qx 'telemetry=0' <<<"$out" || fail "OPENSPEC_TELEMETRY on $1: $out"
  [ "$before" = "$after" ] || fail "kit changed the image's node on $1:"$'\n'"$before"$'\n'"->"$'\n'"$after"
  ok "[$platform] openspec $VERSION runs on $1 without network; telemetry off; image unchanged: $(tr '\n' ' ' <<<"$before")"
}

check_on "$AGENT_IMAGE" "$TAG:agent"
check_on "$OTHER_IMAGE" "$TAG:other"
docker run --rm --entrypoint sh "$TAG:other" -c '. /etc/os-release; echo "os=$ID"' | grep -q '^os=alpine' \
  || fail "$OTHER_IMAGE is expected to be Alpine"
docker run --rm --entrypoint sh "$TAG:other" -c 'command -v node' >/dev/null || fail "$OTHER_IMAGE is expected to have node"
