# Tasks

## 1. Recipe and descriptor

- [x] 1.1 Add the `skills` stage (D2) to `openspec-mixin.dockerfile` and copy the skills from it in the final stage
  - verify: `tests/run.sh` passes
- [x] 1.2 Wrap the skill entries of `openspec-mixin.yaml` in the D3 markers, with a comment that the block is generated
  - verify: `tests/run.sh` passes

## 2. Update command

- [x] 2.1 Create `scripts/set-openspec-version.sh` (D1-D3)
  - verify: with the current default the file stays byte-identical (`git diff --exit-code`); after deleting one entry
    from the block, a run restores it; `2.x`, missing markers, and duplicated markers exit non-zero and change nothing
- [x] 2.2 Add an "Updating OpenSpec" section to `README.md` (the script, then `tests/run.sh`, a nixpkgs bump when the
  Node.js check fails) and point the "OpenSpec version" section to it
  - verify: the documented commands succeed with the current default

## 3. Checks for a chosen version

- [x] 3.1 Add `OPENSPEC_VERSION` to `tests/build.sh` and `tests/run.sh` (D4), documented in their headers and the
  README's "Tests" section
  - verify: `OPENSPEC_VERSION=<other release, same skills> tests/run.sh` passes and `tests/content.sh` reports that
    version; with one entry removed from the block, `tests/build.sh` fails and prints both lists
