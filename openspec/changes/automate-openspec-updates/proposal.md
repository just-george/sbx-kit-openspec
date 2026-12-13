# Proposal

## Why

Following each OpenSpec release takes a human to notice it, bump, fix the README, test, push, and publish; releases
should follow OpenSpec with no manual step and never publish an unchecked build.

## What Changes

- A daily workflow moves the kit to OpenSpec's newest release at least a day old, checks it, and publishes it.
- A failed automatic update publishes nothing and opens an issue.
- Every publication creates a git tag and a GitHub Release named like its image tag.
- A kit fix on an already published OpenSpec version gets a revision tag `X.Y.Z.N`.
- **BREAKING**: a publication fails instead of overwriting a version tag held with another digest; one held with
  the same digest is left as is.
- The npm dependency tree is locked per OpenSpec version.
- Build, check, and release become reusable workflows; runners are pinned.

## Capabilities

### New Capabilities
- `openspec-updates`: detecting, checking, and publishing new OpenSpec releases without a maintainer.

### Modified Capabilities
- `kit-publishing`: revision and immutable tags, git tags and Releases, manual publishing from `main` only.
- `openspec-installation`: the npm dependency tree is locked.

## Impact

`.github/workflows/`, `scripts/`, `openspec-mixin.dockerfile`, `locks/`, `README.md`; out of scope:
updating other pins (nixpkgs, base images, actions, kit-tck), fixes to older OpenSpec versions, signing.
