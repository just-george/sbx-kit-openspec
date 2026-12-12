#!/usr/bin/env bash
# Build stage: builds the kit through the kit frontend into OUT/layout, validates it with kit-tck, and checks each
# platform's image statically (ENV, overlay paths, declared versus shipped skills). See tests/lib.sh for OUT.
#
# OUT              required; an empty directory
# OPENSPEC_VERSION OpenSpec release to build; default: the descriptor's openspecVersion default
# PLATFORMS        default linux/amd64,linux/arm64
# BUILDER          Buildx builder with OCI export; default openspec-mixin-test, created with the docker-container driver
#
# Needs: docker with buildx, jq, curl, sha256sum, tar.
STAGE=build
# shellcheck source=tests/lib.sh
. "$(dirname "$0")/lib.sh"

PLATFORMS=${PLATFORMS:-linux/amd64,linux/arm64}
BUILDER=${BUILDER:-openspec-mixin-test}
version_args=()
[ -z "${OPENSPEC_VERSION:-}" ] || version_args=(--build-arg "openspecVersion=$OPENSPEC_VERSION")

require_out
[ -z "$(ls -A "$OUT")" ] || fail "OUT is not empty: $OUT"

ensure_tck || fail "cannot install kit-tck"
# The default docker driver cannot export OCI layouts.
docker buildx inspect "$BUILDER" >/dev/null 2>&1 \
  || docker buildx create --name "$BUILDER" --driver docker-container >/dev/null

docker buildx build --builder "$BUILDER" --quiet --platform "$PLATFORMS" -f "$ROOT/openspec-mixin.yaml" \
  ${version_args[@]+"${version_args[@]}"} --output "type=oci,dest=$OUT/layout,tar=false,name=$TAG:kit" \
  "$ROOT" >/dev/null
"$TCK" validate --layout "$OUT/layout" kit >/dev/null || "$TCK" validate --layout "$OUT/layout" kit \
  || fail "kit-tck validate"
ok "kit builds for $PLATFORMS and kit-tck validate passes"

"$TCK" inspect --descriptor --format json --layout "$OUT/layout" kit \
  | jq '.results[0].descriptor' >"$OUT/descriptor.json"
jq -r '.provides[] | select(startswith("openspec@")) | ltrimstr("openspec@")' "$OUT/descriptor.json" >"$OUT/version"
[ -s "$OUT/version" ] || fail "descriptor provides no openspec@<version>"
[ -z "${OPENSPEC_VERSION:-}" ] || [ "$(cat "$OUT/version")" = "$OPENSPEC_VERSION" ] \
  || fail "descriptor provides openspec@$(cat "$OUT/version"), not the requested $OPENSPEC_VERSION"
ok "kit is built with OpenSpec $(cat "$OUT/version")"

blob() { echo "$OUT/layout/blobs/sha256/${1#sha256:}"; }

# The image manifest of one platform. The top entry of index.json is a manifest for a single-platform build
# and an image index (platform manifests plus attestations) otherwise.
platform_manifest() { # <os/arch>
  local top type
  top=$(jq -r '.manifests[0].digest' "$OUT/layout/index.json")
  type=$(jq -r '.mediaType' "$(blob "$top")")
  if [ "$type" = application/vnd.oci.image.index.v1+json ]; then
    jq -r --arg os "${1%/*}" --arg arch "${1#*/}" \
      '.manifests[] | select(.platform.os == $os and .platform.architecture == $arch) | .digest' "$(blob "$top")"
  else
    echo "$top"
  fi
}

declared=$(jq -r '.capabilities[] | select(.type == "com.docker.sandbox/agent-skill@1")
  | .config.path | ltrimstr("/usr/share/openspec-mixin/skills/")' "$OUT/descriptor.json" | sort)
[ -n "$declared" ] || fail "descriptor declares no skills"

IFS=, read -ra platforms <<<"$PLATFORMS"
for p in "${platforms[@]}"; do
  s=$(slug "$p")

  # ENV of the platform's image config; sbx merges it into the sandbox.
  manifest=$(platform_manifest "$p")
  [ -n "$manifest" ] || fail "[$p] layout has no image for $p"
  config=$(jq -r '.config.digest' "$(blob "$manifest")")
  jq -r '.config.Env // [] | .[]' "$(blob "$config")" >"$OUT/kit-$s.env"
  grep -qx 'OPENSPEC_TELEMETRY=0' "$OUT/kit-$s.env" || fail "[$p] kit image config lacks OPENSPEC_TELEMETRY=0"
  ok "[$p] kit image sets OPENSPEC_TELEMETRY=0"

  # The overlay as a plain filesystem tree. No RUN, so other platforms need no emulation.
  docker buildx build --builder "$BUILDER" --quiet --platform "$p" \
    --build-context "kit=oci-layout://$OUT/layout:kit" \
    --output "type=tar,dest=$OUT/overlay-$s.tar" - >/dev/null <<'EOF'
FROM scratch
COPY --from=kit / /
EOF
  tar -tf "$OUT/overlay-$s.tar" | sed 's|/$||' | sort -u >"$WORK/overlay-$s.paths"

  unexpected=$(grep -Ev '^(nix|nix/store(/.*)?|opt|opt/openspec-mixin(/.*)?|usr|usr/local|usr/local/bin|usr/local/bin/openspec|usr/share|usr/share/openspec-mixin|usr/share/openspec-mixin/skills(/.*)?|usr/share/sandbox|usr/share/sandbox/kit|usr/share/sandbox/kit/openspec-mixin(/.*)?)$' \
    "$WORK/overlay-$s.paths" || true)
  [ -z "$unexpected" ] || fail "[$p] unexpected paths in the overlay:"$'\n'"$unexpected"
  for f in usr/local/bin/openspec opt/openspec-mixin/node_modules/@fission-ai/openspec/bin/openspec.js; do
    grep -qx "$f" "$WORK/overlay-$s.paths" || fail "[$p] overlay lacks $f"
  done
  ok "[$p] overlay contains only the expected paths ($(du -h "$OUT/overlay-$s.tar" | cut -f1) uncompressed)"

  shipped=$(sed -n 's|^usr/share/openspec-mixin/skills/\([^/]*\)$|\1|p' "$WORK/overlay-$s.paths" | sort)
  [ "$declared" = "$shipped" ] || fail "[$p] declared skills differ from shipped ones"$'\n'"declared: $declared"$'\n'"shipped: $shipped"
  for k in $declared; do
    grep -qx "usr/share/openspec-mixin/skills/$k/SKILL.md" "$WORK/overlay-$s.paths" || fail "[$p] skill $k has no SKILL.md"
  done
  ok "[$p] declared skills equal shipped skills, each with SKILL.md ($(echo "$declared" | wc -l))"
done
