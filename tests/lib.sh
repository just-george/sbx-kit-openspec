# shellcheck shell=bash
# shellcheck disable=SC2034 # globals are used by the scripts that source this file
# Shared helpers of the check stages (build.sh, content.sh, hook.sh). Source it with STAGE set.
#
# Stages hand off through files in OUT:
#   layout/                  the kit as an OCI layout, image tagged "kit"
#   descriptor.json          the published descriptor
#   version                  the OpenSpec version from the descriptor's provides
#   kit-<os>-<arch>.env      each platform's image config ENV
#   overlay-<os>-<arch>.tar  each platform's overlay as a plain tree
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
STAGE=${STAGE:?STAGE must be set before sourcing tests/lib.sh}
TAG=openspec-mixin-test
# shellcheck source=scripts/tools.sh
. "$ROOT/scripts/tools.sh"

# Pinned by image index digest, so a host of either platform pulls its own image.
AGENT_IMAGE=${AGENT_IMAGE:-docker.io/sbx/claude:latest@sha256:ebe5a8def04afd68f9bf018017ac79a74ada4f683508b75e1547182724ccfef0}
# Not Debian (musl) and with its own node on PATH.
OTHER_IMAGE=node:24.22.3-alpine3.23@sha256:3946fb783fdce8a2812136ea694bc95c698c4f4096f3fd18568dc27a8ac389dc

fail() { echo "FAIL [$STAGE]: $*" >&2; exit 1; }
ok() { echo "ok [$STAGE]: $*"; }

# A temporary directory removed when the stage exits, together with the images it registered.
WORK=$(mktemp -d)
CLEANUP_IMAGES=()
cleanup() {
  if [ ${#CLEANUP_IMAGES[@]} -gt 0 ]; then
    docker image rm -f "${CLEANUP_IMAGES[@]}" >/dev/null 2>&1 || true
  fi
  rm -rf "$WORK"
}
trap cleanup EXIT

require_out() {
  [ -n "${OUT:-}" ] || fail "OUT is not set"
  [ -d "$OUT" ] || fail "OUT is not a directory: $OUT"
}

require_artifact() {
  require_out
  local f
  for f in layout descriptor.json version; do
    [ -e "$OUT/$f" ] || fail "artifact missing: no $OUT/$f (run tests/build.sh first)"
  done
}

slug() { echo "${1//\//-}"; } # linux/amd64 -> linux-amd64

host_platform() { docker version --format '{{.Server.Os}}/{{.Server.Arch}}'; }

# Prints the overlay tar of the Docker host's platform, failing when the artifact lacks it.
host_overlay() {
  local p f built=""
  p=$(host_platform)
  f="$OUT/overlay-$(slug "$p").tar"
  if [ ! -f "$f" ]; then
    for f in "$OUT"/overlay-*.tar; do
      [ -e "$f" ] && f=${f##*/overlay-} && built+=" ${f%.tar}"
    done
    fail "artifact has no $p image (built for:${built:- nothing})"
  fi
  echo "$f"
}

# Places an overlay tar over a base image as a new local image: compose <base> <tag> <overlay tar>.
# The local image store already holds the base, so the default builder adds just the overlay layer.
compose() {
  docker pull --quiet "$1" >/dev/null
  docker buildx build --builder default --quiet --load -t "$2" -f - "$(dirname "$3")" >/dev/null <<EOF
FROM $1
ADD $(basename "$3") /
EOF
  CLEANUP_IMAGES+=("$2")
}
