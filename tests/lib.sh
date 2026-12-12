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

# Pinned by image index digest, so a host of either platform pulls its own image.
AGENT_IMAGE=${AGENT_IMAGE:-docker.io/sbx/claude:latest@sha256:ebe5a8def04afd68f9bf018017ac79a74ada4f683508b75e1547182724ccfef0}
# Not Debian (musl) and with its own node on PATH.
OTHER_IMAGE=node:24.22.3-alpine3.23@sha256:3946fb783fdce8a2812136ea694bc95c698c4f4096f3fd18568dc27a8ac389dc

TCK_VERSION=3.0.0-m.13
declare -A TCK_SHA256=(
  [amd64]=9aaf699a662e55c35a2930dd4778a7f4e2317b563d64cc9d21622e6bac6f744c
  [arm64]=5da07a878f6d9b24f54c21eb8e047185e378deb4680196750e2c80b5c675828e
)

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

# Downloads the pinned kit-tck once per cache and sets TCK to its path.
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
    curl -fsSL -o "$WORK/$archive" \
      "https://github.com/docker/sandbox-kit-spec/releases/download/v$TCK_VERSION/$archive"
    echo "${TCK_SHA256[$arch]}  $WORK/$archive" | sha256sum -c --quiet - || fail "kit-tck checksum mismatch"
    mkdir -p "$dir"
    tar -xzf "$WORK/$archive" -C "$dir" kit-tck
  fi
  TCK="$dir/kit-tck"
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
