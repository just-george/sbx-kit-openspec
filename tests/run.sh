#!/usr/bin/env bash
# Tests for the openspec-mixin kit on plain Docker, without sbx.
#
# 1. Build and validation: the kit is built through the kit frontend into an
#    OCI layout and checked with kit-tck; the overlay's paths and skills are
#    compared with the descriptor.
# 2. Content: the overlay is placed over an agent image and over Alpine, and
#    the CLI runs there without network.
# 3. Init hook: the hook command from the descriptor runs in the composed
#    agent image the way lifecycle@1 prescribes (declared env plus baseline,
#    as the hook's user).
#
# How sbx runs hooks and exposes skills is runtime behavior, covered by the
# runtime conformance suite, not here.
#
# Needs: docker with buildx, jq, curl, sha256sum, tar.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
BUILDER=${BUILDER:-openspec-mixin-test}
AGENT_IMAGE=${AGENT_IMAGE:-docker.io/sbx/claude:latest}
# Not Debian (musl) and with its own node on PATH.
OTHER_IMAGE=node:24.22.3-alpine3.23@sha256:3946fb783fdce8a2812136ea694bc95c698c4f4096f3fd18568dc27a8ac389dc
TCK_VERSION=3.0.0-m.13
declare -A TCK_SHA256=(
  [amd64]=9aaf699a662e55c35a2930dd4778a7f4e2317b563d64cc9d21622e6bac6f744c
  [arm64]=5da07a878f6d9b24f54c21eb8e047185e378deb4680196750e2c80b5c675828e
)

WORK=$(mktemp -d)
mkdir "$WORK/ctx"
TAG=openspec-mixin-test
cleanup() {
  docker image rm -f "$TAG:agent" "$TAG:other" >/dev/null 2>&1 || true
  rm -rf "$WORK"
}
trap cleanup EXIT

fail() { echo "FAIL: $*" >&2; exit 1; }
ok() { echo "ok: $*"; }

# --- tools ------------------------------------------------------------------

ensure_tck() {
  local arch
  case "$(uname -m)" in
    x86_64) arch=amd64 ;;
    aarch64 | arm64) arch=arm64 ;;
    *) fail "kit-tck: unsupported architecture $(uname -m)" ;;
  esac
  local dir="${XDG_CACHE_HOME:-$HOME/.cache}/openspec-mixin-tests/kit-tck-$TCK_VERSION-$arch"
  if [ ! -x "$dir/kit-tck" ]; then
    local archive="kit-tck_${TCK_VERSION}_linux_${arch}.tar.gz"
    mkdir -p "$dir"
    curl -fsSL -o "$WORK/$archive" \
      "https://github.com/docker/sandbox-kit-spec/releases/download/v$TCK_VERSION/$archive"
    echo "${TCK_SHA256[$arch]}  $WORK/$archive" | sha256sum -c --quiet - || fail "kit-tck checksum mismatch"
    tar -xzf "$WORK/$archive" -C "$dir" kit-tck
  fi
  TCK="$dir/kit-tck"
}

ensure_builder() {
  # The default docker driver cannot export OCI layouts.
  docker buildx inspect "$BUILDER" >/dev/null 2>&1 \
    || docker buildx create --name "$BUILDER" --driver docker-container >/dev/null
}

# --- 1. build and validation ------------------------------------------------

build_and_validate() {
  docker buildx build --builder "$BUILDER" --quiet -f "$ROOT/openspec-mixin.yaml" \
    --output "type=oci,dest=$WORK/layout,tar=false,name=$TAG:kit" "$ROOT" >/dev/null
  "$TCK" validate --layout "$WORK/layout" kit >/dev/null || "$TCK" validate --layout "$WORK/layout" kit
  ok "kit builds and kit-tck validate passes"

  "$TCK" inspect --descriptor --format json --layout "$WORK/layout" kit \
    | jq '.results[0].descriptor' >"$WORK/descriptor.json"
  VERSION=$(jq -r '.provides[] | select(startswith("openspec@")) | ltrimstr("openspec@")' "$WORK/descriptor.json")
  [ -n "$VERSION" ] || fail "descriptor provides no openspec@<version>"

  # ENV of the kit's image config; sbx merges it into the sandbox.
  local manifest config
  manifest=$(jq -r '.manifests[0].digest | sub("sha256:"; "")' "$WORK/layout/index.json")
  config=$(jq -r '.config.digest | sub("sha256:"; "")' "$WORK/layout/blobs/sha256/$manifest")
  jq -r '.config.Env // [] | .[]' "$WORK/layout/blobs/sha256/$config" >"$WORK/kit.env"
  grep -qx 'OPENSPEC_TELEMETRY=0' "$WORK/kit.env" || fail "kit image config lacks OPENSPEC_TELEMETRY=0"
  ok "kit image sets OPENSPEC_TELEMETRY=0"

  # The overlay as a plain filesystem tree.
  docker buildx build --builder "$BUILDER" --quiet \
    --build-context "kit=oci-layout://$WORK/layout:kit" \
    --output "type=tar,dest=$WORK/ctx/overlay.tar" - >/dev/null <<'EOF'
FROM scratch
COPY --from=kit / /
EOF
  tar -tf "$WORK/ctx/overlay.tar" | sed 's|/$||' | sort -u >"$WORK/overlay.paths"

  local unexpected
  unexpected=$(grep -Ev '^(nix|nix/store(/.*)?|opt|opt/openspec-mixin(/.*)?|usr|usr/local|usr/local/bin|usr/local/bin/openspec|usr/share|usr/share/openspec-mixin|usr/share/openspec-mixin/skills(/.*)?|usr/share/sandbox|usr/share/sandbox/kit|usr/share/sandbox/kit/openspec-mixin(/.*)?)$' \
    "$WORK/overlay.paths" || true)
  [ -z "$unexpected" ] || fail "unexpected paths in the overlay:"$'\n'"$unexpected"
  for p in usr/local/bin/openspec opt/openspec-mixin/node_modules/@fission-ai/openspec/bin/openspec.js; do
    grep -qx "$p" "$WORK/overlay.paths" || fail "overlay lacks $p"
  done
  ok "overlay contains only the expected paths"
  echo "   overlay size: $(du -h "$WORK/ctx/overlay.tar" | cut -f1) uncompressed"

  local declared shipped
  declared=$(jq -r '.capabilities[] | select(.type == "com.docker.sandbox/agent-skill@1") | .config.path | ltrimstr("/usr/share/openspec-mixin/skills/")' \
    "$WORK/descriptor.json" | sort)
  shipped=$(sed -n 's|^usr/share/openspec-mixin/skills/\([^/]*\)$|\1|p' "$WORK/overlay.paths" | sort)
  [ -n "$declared" ] || fail "descriptor declares no skills"
  [ "$declared" = "$shipped" ] || fail "declared skills differ from shipped ones"$'\n'"declared: $declared"$'\n'"shipped: $shipped"
  for s in $declared; do
    grep -qx "usr/share/openspec-mixin/skills/$s/SKILL.md" "$WORK/overlay.paths" || fail "skill $s has no SKILL.md"
  done
  ok "declared skills equal shipped skills, each with SKILL.md ($(echo "$declared" | wc -l))"
}

# --- 2. content on agent images ---------------------------------------------

compose() { # <base image> <tag>
  # The local image store already holds the base, so the default builder
  # adds just the overlay layer instead of exporting the whole image again.
  docker buildx build --builder default --quiet --load -t "$2" -f - "$WORK/ctx" >/dev/null <<EOF
FROM $1
ADD overlay.tar /
EOF
}

kit_env_args() {
  local args=() line
  while IFS= read -r line; do args+=(-e "$line"); done <"$WORK/kit.env"
  printf '%s\n' "${args[@]}"
}

check_on() { # <base image> <tag>
  local env_args out before after
  mapfile -t env_args < <(kit_env_args)
  docker pull --quiet "$1" >/dev/null
  compose "$1" "$2"
  local probe='echo "os=$(. /etc/os-release && echo "$ID")"; echo "node=$(command -v node || true) $(node --version 2>/dev/null || true)"'
  before=$(docker run --rm --network none -u 1000 --entrypoint sh "$1" -c "$probe")
  out=$(docker run --rm --network none -u 1000 "${env_args[@]}" --entrypoint sh "$2" \
    -c "$probe; echo \"version=\$(openspec --version)\"; echo \"telemetry=\$OPENSPEC_TELEMETRY\"")
  after=$(grep -E '^(os|node)=' <<<"$out")
  grep -qx "version=$VERSION" <<<"$out" || fail "openspec --version on $1: $out"
  grep -qx 'telemetry=0' <<<"$out" || fail "OPENSPEC_TELEMETRY on $1: $out"
  [ "$before" = "$after" ] || fail "kit changed the image's node on $1:"$'\n'"$before"$'\n'"->"$'\n'"$after"
  ok "openspec $VERSION runs on $1 without network; telemetry off; image unchanged: $(tr '\n' ' ' <<<"$before")"
}

content_checks() {
  check_on "$AGENT_IMAGE" "$TAG:agent"
  check_on "$OTHER_IMAGE" "$TAG:other"
  grep -q '^os=alpine' < <(docker run --rm --entrypoint sh "$TAG:other" -c '. /etc/os-release; echo "os=$ID"') \
    || fail "$OTHER_IMAGE is expected to be Alpine"
  docker run --rm --entrypoint sh "$TAG:other" -c 'command -v node' >/dev/null || fail "$OTHER_IMAGE is expected to have node"
}

# --- 3. init hook -----------------------------------------------------------

init_hook_checks() {
  local hook user cmd path
  hook=$(jq -c '[.capabilities[] | select(.type == "com.docker.sandbox/lifecycle@1") | .config.install[]] | .[0]' "$WORK/descriptor.json")
  [ "$hook" != null ] || fail "descriptor has no install hook"
  user=$(jq -r '.user' <<<"$hook")
  cmd=$(jq -r '.command | if type == "array" then error("argv hooks not handled") else . end' <<<"$hook")
  [ "$(jq -r '.env | sort | join(",")' <<<"$hook")" = "OPENSPEC_TELEMETRY,WORKSPACE_DIR" ] \
    || fail "hook env is not [WORKSPACE_DIR, OPENSPEC_TELEMETRY]: $hook"
  path=$(docker image inspect "$TAG:agent" --format '{{range .Config.Env}}{{println .}}{{end}}' | sed -n 's/^PATH=//p')

  # Runs as root only to arrange directories; the hook itself runs as its
  # user with nothing but its declared env and the platform baseline.
  docker run --rm -i --network none -u 0 --entrypoint bash \
    -e HOOK_USER="$user" -e HOOK_CMD="$cmd" -e HOOK_PATH="$path" "$TAG:agent" -s <<'EOF'
set -eu
fail() { echo "FAIL: $*" >&2; exit 1; }
hook() { # [WORKSPACE_DIR]
  runuser -u "$HOOK_USER" -- env -i PATH="$HOOK_PATH" HOME="/home/$HOOK_USER" OPENSPEC_TELEMETRY=0 \
    ${1:+WORKSPACE_DIR="$1"} sh -c "$HOOK_CMD"
}
snapshot() { (cd "$1" && find . -printf '%p %U %m %s %T@\n' | sort && find . -type f -exec sha256sum {} + | sort); }

ws=/tmp/ws-empty; install -d -o 1000 -g 1000 "$ws"
hook "$ws" >/dev/null 2>&1 || fail "init failed on an empty workspace"
[ "$(ls -A "$ws")" = openspec ] || fail "init created more than openspec/: $(ls -A "$ws")"
for p in openspec/config.yaml openspec/specs openspec/changes; do [ -e "$ws/$p" ] || fail "init did not create $p"; done
[ -z "$(find "$ws/openspec" ! -uid 1000)" ] || fail "files not owned by uid 1000: $(find "$ws/openspec" ! -uid 1000)"
echo "ok: init creates only openspec/ (config.yaml, specs/, changes/), owned by uid 1000"

before=$(snapshot "$ws"); sleep 1
hook "$ws" >/dev/null 2>&1 || fail "second run failed"
[ "$before" = "$(snapshot "$ws")" ] || fail "second run changed the workspace"
echo "ok: a second run changes nothing"

ws=/tmp/ws-existing; install -d -o 1000 -g 1000 "$ws/openspec"
printf 'schema: custom\n' >"$ws/openspec/config.yaml"; chown -R 1000:1000 "$ws"
before=$(snapshot "$ws"); sleep 1
hook "$ws" >/dev/null 2>&1 || fail "run on an existing setup failed"
[ "$before" = "$(snapshot "$ws")" ] || fail "existing openspec/ was changed"
echo "ok: an existing openspec/ is left unchanged"

hook >/dev/null 2>&1 || fail "run without WORKSPACE_DIR failed"
echo "ok: no WORKSPACE_DIR exits 0"

ws=/tmp/ws-readonly; install -d -o 0 -g 0 -m 0555 "$ws"
if hook "$ws" >/dev/null 2>&1; then fail "init on an unwritable workspace exited 0"; fi
echo "ok: init on an unwritable workspace exits non-zero"
EOF
}

ensure_tck
ensure_builder
build_and_validate
content_checks
init_hook_checks
echo "all checks passed"
