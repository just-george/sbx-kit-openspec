# Tasks

## 1. Descriptor and test script

- [x] 1.1 Create `openspec-mixin.yaml` as a v3 mixin (D1) whose recipe is `openspec-mixin.dockerfile`
  - verify: `kit-tck validate --layout` passes on the built kit (once 2.3 exists)
- [x] 1.2 Create `tests/run.sh`, stopping at the first failed check, with the build and `kit-tck` validation of D8
  - verify: it passes once 2.3 exists and fails when validation fails

## 2. Recipe

- [x] 2.1 Add the `nix` stage (D2, D3) with a pinned `nixos/nix` image and nixpkgs commit
  - verify: the kit builds for linux/amd64 and linux/arm64
- [x] 2.2 Add the `openspecVersion` arg (D6) and the `openspec` stage (D3)
  - verify: the recipe's `openspec --version` check passes for the default
- [x] 2.3 Add the final `FROM scratch` stage with the wrapper (D4) and a check of the overlay's paths
  - verify: `tests/run.sh` finds only the expected paths and prints the overlay size
- [x] 2.4 Add one `agent-skill@1` entry per skill (D5) and the declared-versus-shipped check
  - verify: `tests/run.sh` reports equal lists, each skill with a `SKILL.md`

## 3. CLI on agent images

- [x] 3.1 Add the content checks of D8 over `docker.io/sbx/claude`
  - verify: `openspec --version` prints the default, telemetry is off, `command -v node` is unchanged
- [x] 3.2 Add the same checks over an Alpine image with its own Node.js
  - verify: they pass and the image's own `node` is unchanged

## 4. Project initialization

- [x] 4.1 Add the install hook (D7)
  - verify: the checks of 4.2 pass
- [x] 4.2 Add the init hook checks of D8 for empty, initialized, missing, and unwritable workspaces
  - verify: `tests/run.sh` passes all five hook checks

## 5. Agent context

- [x] 5.1 Add the `agent-context@2` capability
  - verify: in a sandbox on the host, the agent states the three facts of the spec

## 6. Documentation

- [x] 6.1 Add `README.md`: usage, version override, platforms, size, build hosts, builder note, tests
  - verify: the arg name in the README matches the descriptor

## 7. Final check

- [x] 7.1 Run `tests/run.sh` from a clean Docker state
  - verify: all checks pass
