#!/usr/bin/env bash
# Publishes the kit that the checks built and checked in OUT, without rebuilding it: copies OUT/layout unchanged to
# <image>:<TAG> for every image, then requires each pushed reference to have the layout's index digest and to pass
# kit-tck validate. With LATEST=1 it then does the same for <image>:latest, so latest moves only after every release
# tag is verified.
#
# A release tag is never changed: before anything is pushed, a registry that holds <TAG> with another digest fails the
# run, and one that holds it with the layout's digest is not pushed to again, so rerunning a publication is safe.
#
# usage: OUT=<dir> [TAG=<tag>] [LATEST=1] scripts/publish.sh <image>...
#
# OUT     required; the output of tests/build.sh (layout/ and version)
# TAG     the release tag, OUT/version or OUT/version.N (see scripts/release-tag.sh); default OUT/version
# LATEST  1 also tags latest; default 0
#
# Registry credentials come from docker login. A localhost registry is used over plain HTTP.
# Needs: jq, curl, sha256sum, tar.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
# shellcheck source=scripts/tools.sh
. "$ROOT/scripts/tools.sh"

fail() { echo "FAIL [publish]: $*" >&2; exit 1; }
ok() { echo "ok [publish]: $*"; }

[ $# -gt 0 ] || fail "usage: OUT=<dir> [LATEST=1] $0 <image>..."
[ -n "${OUT:-}" ] || fail "OUT is not set"
for f in layout/index.json version; do
  [ -e "$OUT/$f" ] || fail "artifact missing: no $OUT/$f (run tests/build.sh first)"
done
case "${LATEST:-0}" in 0 | 1) ;; *) fail "LATEST must be 0 or 1, not $LATEST" ;; esac

version=$(cat "$OUT/version")
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "OUT/version is not a version: $version"
tag=${TAG:-$version}
[[ $tag == "$version" || ($tag == "$version".* && ${tag#"$version".} =~ ^[1-9][0-9]*$) ]] \
  || fail "TAG $tag is neither $version nor $version.<N> (the artifact carries OpenSpec $version)"
[ "$(jq '.manifests | length' "$OUT/layout/index.json")" = 1 ] || fail "OUT/layout must hold exactly one image"
# The image's name in the layout, as tests/build.sh exports it.
layout_ref=$(jq -r '.manifests[0].annotations["org.opencontainers.image.ref.name"] // empty' "$OUT/layout/index.json")
[ -n "$layout_ref" ] || fail "OUT/layout has no image name"
digest=$(jq -r '.manifests[0].digest' "$OUT/layout/index.json")

for image in "$@"; do
  last=${image##*/}
  if [ "$image" = "$last" ] || [[ $last == *[:@]* ]]; then
    fail "not an image name with a registry and without tag or digest: $image"
  fi
done

ensure_regctl || fail "cannot install regctl"
ensure_tck || fail "cannot install kit-tck"

regctl() {
  local host=${1%%/*} flags=()
  [[ $host =~ ^(localhost|127\.0\.0\.1)(:[0-9]+)?$ ]] && flags=(--host "reg=$host,tls=disabled")
  shift
  "$REGCTL" ${flags[@]+"${flags[@]}"} "$@"
}

# held <ref>: the digest a registry holds for <ref>, or nothing when the tag does not exist there.
held() {
  local ref=$1 image=${1%:*} tag=${1##*:} tags
  tags=$(regctl "$ref" tag ls "$image" 2>&1) || {
    # A repository nobody has pushed to yet has no tags rather than an error, on registries that report it so.
    [[ $tags == *"not found"* || $tags == *NAME_UNKNOWN* ]] && return 0
    fail "$image: cannot list its tags: $tags"
  }
  grep -qxF "$tag" <<<"$tags" || return 0
  regctl "$ref" image digest "$ref" || fail "$ref: cannot read its digest"
}

# publish <tag> <image>...: pushes the layout to every <image>:<tag>, then verifies each. Unless the tag is latest,
# an existing tag with another digest fails before any push, and one with the layout's digest is left as it is.
publish() {
  local tag=$1 image ref pushed have todo=()
  shift
  for image in "$@"; do
    ref="$image:$tag"
    if [ "$tag" != latest ]; then
      have=$(held "$ref") || exit 1
      if [ "$have" = "$digest" ]; then
        ok "$ref already has the checked digest $digest; not pushed"
        continue
      fi
      [ -z "$have" ] || fail "$ref: already published with digest $have, not the checked $digest; release tags never change"
    fi
    todo+=("$image")
  done
  for image in ${todo[@]+"${todo[@]}"}; do
    ref="$image:$tag"
    regctl "$ref" image copy "ocidir://$OUT/layout:$layout_ref" "$ref" >/dev/null || fail "$ref: push failed"
  done
  for image in "$@"; do
    ref="$image:$tag"
    pushed=$(regctl "$ref" image digest "$ref") || fail "$ref: cannot read its digest"
    [ "$pushed" = "$digest" ] || fail "$ref: digest $pushed, not the checked $digest"
    "$TCK" validate "$ref" >/dev/null || "$TCK" validate "$ref" >&2 || fail "$ref: kit-tck validate"
    ok "$ref has the checked digest $digest and kit-tck validate passes"
  done
}

publish "$tag" "$@"
[ "${LATEST:-0}" = 0 ] || publish latest "$@"
