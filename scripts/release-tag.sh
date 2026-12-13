#!/usr/bin/env bash
# Prints the release tag of a commit, from the git tags of the OpenSpec version its descriptor defaults to (V):
#   released <tag>  the commit already carries the release tag <tag> (V or V.N)
#   new <tag>       it does not: <tag> is V when no release of V exists, else V.N one above the highest
# Git tags are the record of what was published, so fetch them first (a shallow clone without tags sees none).
#
# usage: [VERSION=<V>] scripts/release-tag.sh [<commit>]
#
# commit   default HEAD
# VERSION  default: the default of openspecVersion in openspec-mixin.yaml at <commit>
set -euo pipefail

fail() { echo "release-tag: $*" >&2; exit 1; }

[ $# -le 1 ] || fail "usage: [VERSION=<V>] $0 [<commit>]"
commit=$(git rev-parse --verify --quiet "${1:-HEAD}^{commit}") || fail "not a commit: ${1:-HEAD}"

version=${VERSION:-}
if [ -z "$version" ]; then
  version=$(git show "$commit:openspec-mixin.yaml" | awk '
    /^  openspecVersion:$/ { in_arg = 1; next }
    in_arg && /^  [^ ]/ { exit }
    in_arg && /^    default: / { sub(/^    default: /, ""); gsub(/"/, ""); print; exit }
  ') || fail "cannot read openspec-mixin.yaml at $commit"
fi
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "not an OpenSpec version: '$version'"

# The release tags of V, as N (V itself is 0), highest first.
revisions() { # [git tag options]
  git tag --list "$@" | awk -v v="$version" '
    $0 == v { print 0; next }
    index($0, v ".") == 1 && substr($0, length(v) + 2) ~ /^[1-9][0-9]*$/ { print substr($0, length(v) + 2) }
  ' | sort -rn
}
tag_of() { if [ "$1" = 0 ]; then echo "$version"; else echo "$version.$1"; fi; }

own=$(revisions --points-at "$commit" | head -n1)
if [ -n "$own" ]; then
  echo "released $(tag_of "$own")"
  exit 0
fi
highest=$(revisions | head -n1)
if [ -z "$highest" ]; then
  echo "new $version"
else
  echo "new $(tag_of $((highest + 1)))"
fi
