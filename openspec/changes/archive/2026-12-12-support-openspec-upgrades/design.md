# Design

## Context

- `agent-skill@1` takes one skill per entry with a literal `path`, so the descriptor needs one entry per skill.
- The kit frontend takes build args by their kit-arg name: `--build-arg openspecVersion=<v>`.

## Decisions

**D1.** `scripts/set-openspec-version.sh <version>` checks the arg's `pattern`, sets the default, and regenerates the
skills (D2, D3) in one step; a separate "sync skills" command could leave default and skills from different releases.

**D2.** Skills come from a new recipe stage `skills` (`FROM scratch`, `/skills` only) that the final stage copies from;
the script builds it with `--target skills --output type=local`. A separate `openspec init` would duplicate the recipe.

**D3.** The entries sit between `# BEGIN generated: openspec skills` and `# END generated: openspec skills`, rewritten
sorted by name; missing or duplicated markers abort. `yq` was rejected: it reformats the file and adds a dependency.

**D4.** `tests/build.sh` passes `OPENSPEC_VERSION` (from `tests/run.sh`) as `--build-arg openspecVersion` and requires
`provides` to match it. Its existing declared-versus-shipped skill check covers stale declarations; no new check.

## Risks / Trade-offs

- [A release needs a newer Node.js than the pinned nixpkgs] → The script passes, since the recipe checks the version
  with the build image's node, but `tests/content.sh` fails; bump the nixpkgs commit.
