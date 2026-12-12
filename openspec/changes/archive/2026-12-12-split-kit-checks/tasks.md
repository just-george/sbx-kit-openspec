# Tasks

## 1. Shared library

- [x] 1.1 Create `tests/lib.sh` (D1) with the helpers of `tests/run.sh`, the pinned `kit-tck` download, and pins (D6)
  - verify: `shellcheck tests/lib.sh` passes; `docker buildx imagetools inspect` lists amd64 and arm64 for each pin

## 2. Build stage

- [x] 2.1 Create `tests/build.sh` (D2-D5) from `build_and_validate`, keeping `BUILDER` and its default builder
  - verify: on an empty `OUT` it writes every D2 file for both platforms, each `.env` has `OPENSPEC_TELEMETRY=0`, and
    a non-empty `OUT` is refused
- [x] 2.2 Make every failing check name its stage, the check, and, for static checks, the platform
  - verify: with a skill entry removed from the descriptor, `tests/build.sh` fails and names all three

## 3. Run-time stages

- [x] 3.1 Create `tests/content.sh` from `content_checks`
  - verify: it passes on the `OUT` of 2.1, leaves the checksum of every `OUT/layout` file unchanged, and fails with
    "artifact missing" on an empty `OUT`
- [x] 3.2 Move the heredoc into `tests/hook-checks.sh` (D7) and create `tests/hook.sh` from `init_hook_checks`
  - verify: it passes on the `OUT` of 2.1 and `shellcheck` passes on both files

## 4. Entry point and documentation

- [x] 4.1 Reduce `tests/run.sh` to the orchestrator of D1
  - verify: it passes from a clean Docker state and with `PLATFORMS=linux/amd64`; no composed test images remain
- [x] 4.2 Update the "Tests" section of `README.md`: stages, `OUT`, `PLATFORMS`, running one stage
  - verify: each documented command runs as written
