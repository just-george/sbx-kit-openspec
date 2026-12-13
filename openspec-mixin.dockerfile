# syntax=docker/dockerfile:1

# Node.js from a pinned nixpkgs commit. A Nix closure carries its own C
# library and loader, so it runs on any agent image. Nix crashes under
# emulation, so evaluate on the build platform and select the target system.
FROM --platform=$BUILDPLATFORM nixos/nix:2.35.2@sha256:7a007c766426c1877758ddc5cb87a965ac131fc78c582ce0083d922d51ae945c AS nix
ARG TARGETARCH
WORKDIR /src
COPY <<'EOF' flake.nix
{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/31ecbaca1bdefa45dffc409f0250bd8039ea0010";
  outputs = { self, nixpkgs }:
    let
      forAll = f: nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ]
        (system: f nixpkgs.legacyPackages.${system});
    in {
      packages = forAll (pkgs: { default = pkgs.nodejs-slim_24; });
    };
}
EOF
RUN case "$TARGETARCH" in \
      amd64) system=x86_64-linux ;; \
      arm64) system=aarch64-linux ;; \
      *) echo "unsupported TARGETARCH: $TARGETARCH" >&2; exit 1 ;; \
    esac \
 && nix --extra-experimental-features 'nix-command flakes' build \
      ".#packages.${system}.default"
# The wrapper runs OpenSpec with this node by absolute path, so the agent
# image's own node, if any, is neither used nor changed.
RUN mkdir -p /out/nix/store /out/usr/local/bin \
 && cp -a $(nix-store --query --requisites result) /out/nix/store/ \
 && printf '#!/bin/sh\nexec %s/bin/node /opt/openspec-mixin/node_modules/@fission-ai/openspec/bin/openspec.js "$@"\n' \
      "$(readlink -f result)" > /out/usr/local/bin/openspec \
 && chmod 0755 /out/usr/local/bin/openspec

# Resolves the dependency tree of an OpenSpec release, for scripts/set-openspec-version.sh to record in
# locks/<version>/. Only that script builds it; the kit itself installs from the recorded lock.
FROM --platform=$BUILDPLATFORM node:24.22.3-trixie-slim@sha256:4d00acb4bcc42c454c4eb801526f7ad7f772ea3bd4fd168c5cc2e384abcbb9d4 AS lock-resolve
ARG OPENSPEC_VERSION
WORKDIR /lock
RUN printf '{\n  "private": true\n}\n' > package.json \
 && npm install --package-lock-only --save-exact --no-audit --no-fund "@fission-ai/openspec@${OPENSPEC_VERSION}"

FROM scratch AS lock
COPY --from=lock-resolve /lock/package.json /lock/package-lock.json /

# OpenSpec is pure JavaScript, so one build-platform install serves every
# target. The same install generates the skills, so they match the CLI.
FROM --platform=$BUILDPLATFORM node:24.22.3-trixie-slim@sha256:4d00acb4bcc42c454c4eb801526f7ad7f772ea3bd4fd168c5cc2e384abcbb9d4 AS openspec
ARG OPENSPEC_VERSION
ENV OPENSPEC_TELEMETRY=0
WORKDIR /opt/openspec-mixin
# The build fails here, naming the version, when the repository has no lock for it.
COPY locks/${OPENSPEC_VERSION}/package.json locks/${OPENSPEC_VERSION}/package-lock.json ./
RUN npm ci --omit=dev --no-audit --no-fund \
 && test "$(node node_modules/@fission-ai/openspec/bin/openspec.js --version)" = "${OPENSPEC_VERSION}"
WORKDIR /tmp/skills
RUN node /opt/openspec-mixin/node_modules/@fission-ai/openspec/bin/openspec.js \
      init --tools agents --scope project \
 && mkdir /skills \
 && cp -a .agents/skills/openspec-* /skills/

# Only the skills, for scripts/set-openspec-version.sh to list without exporting the Node image.
FROM scratch AS skills
COPY --from=openspec /skills /

FROM scratch
COPY --from=nix /out/ /
COPY --from=openspec /opt/openspec-mixin /opt/openspec-mixin
COPY --from=skills / /usr/share/openspec-mixin/skills
ENV OPENSPEC_TELEMETRY=0
