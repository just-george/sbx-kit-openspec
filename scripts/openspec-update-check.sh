#!/usr/bin/env bash
# Prints the OpenSpec release an update run moves the kit to, or nothing: the newest version of the form X.Y.Z that npm
# published at least 24 hours before NOW, when it is newer than the kit's default version. Pre-releases and dist-tags
# play no part.
#
# usage: [NOW=<time>] scripts/openspec-update-check.sh <npm-time.json> <default-version>
#
# npm-time.json    the output of `npm view @fission-ai/openspec time --json`
# default-version  the default of openspecVersion in openspec-mixin.yaml
# NOW              any time `date -d` reads; default: the current time
#
# Needs: jq, GNU date and sort.
set -euo pipefail

COOLDOWN=$((24 * 60 * 60))

fail() { echo "openspec-update-check: $*" >&2; exit 1; }

[ $# -eq 2 ] || fail "usage: [NOW=<time>] $0 <npm-time.json> <default-version>"
times=$1 default=$2
[[ $default =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "not a version: '$default'"
now=$(date -u -d "${NOW:-now}" +%s) || fail "cannot read NOW: $NOW"

# npm's times carry milliseconds, which jq's ISO 8601 parser does not accept.
newest=$(jq -r --argjson now "$now" --argjson cooldown "$COOLDOWN" '
  to_entries[]
  | select(.key | test("^[0-9]+\\.[0-9]+\\.[0-9]+$"))
  | select($now - (.value | sub("\\.[0-9]+Z$"; "Z") | fromdateiso8601) >= $cooldown)
  | .key
' "$times" | sort -V | tail -n1) || fail "cannot read release times from $times"

[ -n "$newest" ] || exit 0
[ "$newest" != "$default" ] || exit 0
[ "$(printf '%s\n%s\n' "$default" "$newest" | sort -V | tail -n1)" = "$newest" ] || exit 0
echo "$newest"
