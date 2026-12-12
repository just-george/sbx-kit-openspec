# Proposal

## Why

The kit is usable only from a local checkout, whose first use builds Nix and npm; published images let anyone run
`sbx run <agent> --kit <image>:<version>`, choose the OpenSpec version by tag, and get a release in one manual action.

## What Changes

- A manually started GitHub Actions workflow builds the kit once, checks it, pushes exactly that artifact, and
  validates it.
- Before publishing, the run-time checks run on both an amd64 and an arm64 runner.
- A release is tagged with its OpenSpec version; `latest` moves only on request.
- Releases go to GHCR, and also to Docker Hub when a Docker Hub image name is configured.
- `sourceUrl` points to this kit's repository instead of OpenSpec's.
- Running published releases and the one-time maintainer setup are documented.

## Capabilities

### New Capabilities
- `kit-publishing`: publishing, tagging, checking, and validating releases, and running a published one.

### Modified Capabilities
- `kit-descriptor`: the descriptor links to the kit's own repository.

## Impact

`.github/workflows/publish.yml`, `scripts/publish.sh`, `scripts/tools.sh` (new), `tests/lib.sh`, `openspec-mixin.yaml`,
`README.md`; out of scope: detecting new OpenSpec releases, revision tags, signing.
