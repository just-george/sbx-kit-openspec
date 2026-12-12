#!/usr/bin/env bash
# Checks of the openspec-mixin kit on plain Docker, without sbx: runs the build, content, and init-hook stages in
# order and stops at the first failure. Each stage can also be run on its own; see tests/lib.sh for the hand-off.
#
#   tests/build.sh    build the kit into OUT, validate it with kit-tck, check each platform statically
#   tests/content.sh  run the CLI from the overlay over an agent image and over Alpine, without network
#   tests/hook.sh     run the install hook from the descriptor against prepared workspaces
#
# OUT               default: a temporary directory, removed afterwards; if given, it must be empty and is kept
# OPENSPEC_VERSION  OpenSpec release to build and check; default: the descriptor's openspecVersion default
# PLATFORMS         default linux/amd64,linux/arm64; e.g. PLATFORMS=linux/amd64 for a faster local run
#
# How sbx runs hooks and exposes skills is runtime behavior, covered by the runtime conformance suite, not here.
set -euo pipefail

dir=$(dirname "$0")
if [ -z "${OUT:-}" ]; then
  OUT=$(mktemp -d)
  trap 'rm -rf "$OUT"' EXIT
fi
export OUT

"$dir/build.sh"
"$dir/content.sh"
"$dir/hook.sh"
echo "all checks passed"
