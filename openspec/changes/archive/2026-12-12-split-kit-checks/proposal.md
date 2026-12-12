# Proposal

## Why

`tests/run.sh` builds the kit into a temporary directory, checks it, and deletes it in one process: the checked
artifact cannot be kept for later use, and a failure can be neither rerun nor located by stage.

## What Changes

- The checks split into build, content, and init-hook stages that run separately.
- The content and init-hook stages check an already built artifact without rebuilding it.
- The build produces one OCI layout for linux/amd64 and linux/arm64 and checks it statically per platform.
- `tests/run.sh` stays the local entry point and runs all stages.
- The init-hook script moves out of its heredoc into its own file.
- The agent image is pinned by digest instead of `latest`.

## Capabilities

### New Capabilities
- `kit-checks`: how the kit's automated checks are structured and run.

## Impact

`tests/`, `README.md`; out of scope: changing what any check verifies, running the checks on arm64 hosts, pushing the
artifact.
