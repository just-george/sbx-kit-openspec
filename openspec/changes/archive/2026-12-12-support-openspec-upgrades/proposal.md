# Proposal

## Why

The `agent-skill@1` entries in `openspec-mixin.yaml` are written by hand, so moving to an OpenSpec release that adds,
removes, or renames a skill needs a hand edit, and the checks can only build the default version.

## What Changes

- One command sets the default `openspecVersion` and regenerates the skill entries from that release's skills.
- The skill entries become a generated block of the descriptor.
- The checks' build stage accepts an OpenSpec version; without one it uses the default.
- The upgrade procedure is documented.

## Capabilities

### Modified Capabilities
- `openspec-skills`: skill declarations are generated from the kit's OpenSpec version.
- `kit-checks`: the checks run for a chosen OpenSpec version and fail on out-of-date skill declarations.
- `kit-descriptor`: the documentation covers moving to a new OpenSpec release.

## Impact

`scripts/set-openspec-version.sh` (new), `openspec-mixin.yaml`, `openspec-mixin.dockerfile`, `tests/build.sh`,
`tests/run.sh`, `README.md`; out of scope: detecting new releases, bumping nixpkgs for a newer Node.js.
