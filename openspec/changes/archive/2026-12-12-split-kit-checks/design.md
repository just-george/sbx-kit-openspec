# Design

## Context

- In a multi-platform OCI layout the top entry of `index.json` is an image index, not a manifest.
- The kit frontend builds every platform from `$BUILDPLATFORM`, so a two-platform build needs no emulation.
- Separate CI steps and shells share the workspace but not the environment.

## Decisions

- D1. Stages are separate scripts `tests/build.sh`, `tests/content.sh`, `tests/hook.sh` over shared `tests/lib.sh`, and
  `tests/run.sh` runs them in order; subcommands of one script would keep today's implicit shared globals.
- D2. Stages hand off through files in a caller-given `OUT`: `layout/` (image tagged `kit`), `descriptor.json`,
  `version`, `kit-<os>-<arch>.env`, `overlay-<os>-<arch>.tar`; environment variables would not survive between steps.
- D3. `tests/build.sh` refuses a non-empty `OUT`, so a stale artifact is never checked; cleaning `OUT` itself could
  delete a wrong directory.
- D4. ENV is read per platform from that platform's manifest; today's `.manifests[0]` lookup reaches the index, not a
  config, once the layout has two platforms.
- D5. `PLATFORMS` defaults to `linux/amd64,linux/arm64` and the run-time stages use the host platform's overlay; a
  host-only build would leave the other platform's content unchecked.
- D6. Images are pinned by image index digest; a platform manifest digest gives a host of the other platform the wrong
  image.
- D7. The init-hook script becomes `tests/hook-checks.sh`, run inside the composed image; as a heredoc it cannot be
  checked by `shellcheck`.

## Risks / Trade-offs

- [A default local run builds both platforms and takes longer] -> `PLATFORMS=linux/amd64 tests/run.sh` locally.
- [The pinned agent image goes stale] -> Bump the digest deliberately; it is one line in `tests/lib.sh`.
