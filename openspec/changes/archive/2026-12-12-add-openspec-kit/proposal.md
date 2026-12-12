# Proposal

## Why

Agents in Docker Sandboxes (`sbx`) start without OpenSpec: every project would have to install the CLI and the
skills and initialize `openspec/` by hand.

## What Changes

- A v3 mixin kit for any built-in agent, applied with `sbx run <agent> --kit <path>`.
- The `openspec` CLI with its own Node.js, independent of the agent image.
- The OpenSpec skills of the same release, exposed to the agent.
- `openspec/` initialized at sandbox creation in a project that has none.
- OpenSpec telemetry off; no network access requested for the sandbox.
- Automated checks on plain Docker, without `sbx`.

## Capabilities

### New Capabilities
- `kit-descriptor`: the kit is a valid v3 mixin applicable to any built-in agent.
- `openspec-installation`: the sandbox has a working `openspec` CLI of the kit's OpenSpec version.
- `openspec-initialization`: a project without OpenSpec gets `openspec/` at sandbox creation.
- `openspec-skills`: the agent has the skills of the kit's OpenSpec version.

## Impact

`openspec-mixin.yaml`, `openspec-mixin.dockerfile`, `tests/run.sh`, `README.md`; out of scope: upgrading an existing
`openspec/`, publishing to a registry, platforms other than Linux amd64 and arm64.
