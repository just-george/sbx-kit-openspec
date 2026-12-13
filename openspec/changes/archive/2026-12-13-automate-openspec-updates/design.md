# Design

## Context

- Commits, PRs, and tags made with `GITHUB_TOKEN` start no workflows, so an update run must check and publish itself.
- The ruleset on `main` blocks only deletion and non-fast-forward pushes; the default workflow token is read-only.
- `sbx` reads a version-shaped image tag as the version of the kit's unversioned `provides` (kit spec v3 §4).
- In a public repository, a scheduled workflow is disabled after 60 days without repository activity.
- GHCR and Docker Hub hold `2.2.0` (built from `493d125`) and `2.3.0` (from `137f1b5`); the repository has no tags.

## Decisions

**D1.** Detection reads `npm view @fission-ai/openspec time --json` and takes, by `sort -V`, the newest `X.Y.Z` key
at least 24 hours old; the cron is `17 4 * * *` (UTC, off the hour, when GitHub delays runs least). Waiting for
`dist-tags.latest` to age was rejected: releases under a day apart would hold the kit back indefinitely. Renovate was
rejected: it cannot regenerate the skills or the lockfile, since `postUpgradeTasks` is self-hosted only.

**D2.** `scripts/release-tag.sh` derives the release tag from git tags for the default version V: the commit's own
`V`/`V.N` tag means already released; otherwise `V` if no such tag exists, else the next `V.N`. Git tags are the single
record for both registries. `V-N` was rejected: semver sorts it below `V`; `V+N` is not a valid image tag.
Kit spec v3 §5.2 versions are dotted segments of any count compared numerically, so `V.N` is version-shaped and
above `V`, and the explicit `openspec@V` outranks the tag anyway; `kit-tck validate` passes on a `:2.3.0.1` push.

**D3.** Workflows: reusable `kit.yml` (build, check, as now) and `release.yml` (D5, environment `release`), both taking
the commit SHA; `publish.yml` calls them for `github.sha`; `update.yml` runs `bump` (D4), `kit.yml`, `advance-main`,
`release.yml` with `latest`. One `concurrency` group spans `publish.yml` and `update.yml`, since both allocate tags.

**D4.** `bump` runs `scripts/set-openspec-version.sh V`, commits "Move the kit to OpenSpec V" as
`github-actions[bot]`, and force-pushes it to the branch `openspec-update`; `advance-main` pushes that SHA to `main`
fast-forward only; it and `release.yml` run only on `main`, so a run elsewhere only checks and reports. Committing to
`main` before the checks was rejected (spec: checks first); a PR was rejected (it starts no checks without a GitHub
App token).

**D5.** `release.yml` computes the tag (D2), stops successfully if the commit is released, and runs
`TAG=<tag> scripts/publish.sh`: before any push it fails if a registry holds the tag with another digest and skips one
with the same digest, so a rerun of a failed job is safe. Then `gh release create <tag> --target <sha>`.

**D6.** Locks live in `locks/<V>/` (`package.json`, `package-lock.json`); a Dockerfile `lock` stage generates them,
`set-openspec-version.sh` writes them only when missing, keeping reruns idempotent, and the `openspec` stage runs
`npm ci` from them. One root lockfile was rejected: it would make building another version impossible.

**D7.** A last `report` job runs on failure (`issues: write`): it comments on the open issue titled
"OpenSpec V update failed" or opens it, naming the failed job and the run URL; a successful release of V closes it.

**D8.** Each update run calls the API to enable `update.yml` (`actions: write`), which resets the 60-day timer. Dummy
commits were rejected: they would add noise to the history.

**D9.** Runners are `ubuntu-24.04` and `ubuntu-24.04-arm`, so both platforms are checked on the same OS release, and
a runner image change is a visible edit, not a silent one.

## Risks / Trade-offs

- [A malicious release stays undetected for 24 hours] → Accepted: the lockfile and the checks limit what it reaches.
- [`main` is moved, then the release fails] → The next run resumes the publication (spec: Resumed publication).
- [Main moves between `bump` and `advance-main`] → The push is rejected and reported; the next run starts afresh.

## Migration Plan

Tag `493d125` as `2.2.0` and `137f1b5` as `2.3.0` with Releases before the first update run; otherwise D2 would treat
`2.3.0` as unreleased and D5 would fail on its digest.
