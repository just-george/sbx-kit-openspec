# Design

## Context

- Built-in agents (`claude`, `codex`, ...) are v3 workload kits; a mixin added to them with `--kit` must be v3
  (`sbx` v0.45+).
- A mixin is an overlay on the workload's filesystem; its image ENV merges into the sandbox.
- `install` hooks run once before the agent starts, as `"0"` or `agent`, with only the env names they list.
- `agent-skill@1` takes a literal path whose `SKILL.md` is already in the image; a hook cannot produce skills.
- A Nix closure carries its own C library and loader, so it runs on any Linux of the same architecture.
- `@fission-ai/openspec` is pure JavaScript and needs Node.js 22.20+.
- `openspec init --tools none --scope project` writes only `openspec/`; `--tools agents` also writes the skills to
  `.agents/skills/`; without `--scope project` init targets `~/.claude/skills` and fails in a sandbox.

## Decisions

- D1. `kind: mixin` on schema v3, added with `--kit`: v1/v2 kits cannot be combined with v3 built-in agents.
- D2. Node.js, the CLI, and the skills are baked into the overlay, Node.js from Nix: a nodejs.org or distro binary
  depends on the agent image's glibc, and installing in a hook ties the kit to one package manager and needs network.
- D3. Nix evaluates on `$BUILDPLATFORM` and selects the target system, because Nix crashes under emulation; one
  build-platform `npm install` serves all targets and generates the skills, so they always match the CLI.
- D4. The `openspec` wrapper runs the closure's `node` by absolute path instead of putting it on `PATH`, so the agent
  image's own `node` is neither used nor shadowed.
- D5. One hand-written `agent-skill@1` entry per generated skill, compared with the image by the tests: the
  descriptor is static, so the list cannot be derived at creation.
- D6. The OpenSpec version is a build-phase arg, not a create-phase one: skills must be in the image, so the CLI and
  the skills match only if both come from the build.
- D7. The install hook runs as `agent`, not `"0"`, so `openspec/` belongs to the user; a failed init exits non-zero so
  `sbx` reports it.
- D8. `tests/run.sh` runs on plain Docker without `sbx` and runs the hook from the descriptor with only its declared
  env; how `sbx` runs hooks and exposes skills is runtime behavior, checked by the `kit-tck runtime` suite instead.

## Risks / Trade-offs

- [The v3 spec is experimental] -> Keep the descriptor minimal; state the minimum `sbx` version.
- [A new OpenSpec release needs a newer Node.js] -> The CLI check in `tests/run.sh` fails; bump the nixpkgs commit.
- [A new release adds or renames skills] -> The declared-versus-shipped check (D5) fails until the list is updated.
- [The project has its own `openspec-*` skills] -> The agent sees both copies; which one it uses is up to the agent.
- [Host Buildx uses the `docker` driver, which cannot export OCI] -> `SBX_KIT_BUILDER=sandbox` or a
  `docker-container` builder.
