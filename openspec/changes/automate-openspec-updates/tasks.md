# Tasks

## 1. Spike

- [x] 1.1 Push an `OUT/layout` from `tests/build.sh` to a local `registry:2` as `:2.3.0.1`, run `kit-tck validate` on
  it, and read in the kit spec how a tag maps to the `provides` version; record the result under D2
  - verify: `kit-tck validate` passes and the kit spec accepts a four-part tag; otherwise stop and ask the user (D2)

## 2. Locked dependencies

- [x] 2.1 Add the `lock` stage and install with `npm ci` from `locks/<V>/` in `openspec-mixin.dockerfile` (D6)
  - verify: with `locks/2.3.0/` present `tests/run.sh` passes; `OPENSPEC_VERSION=2.2.0 tests/build.sh` without
    `locks/2.2.0/` fails with a message naming 2.2.0
- [x] 2.2 Make `scripts/set-openspec-version.sh` write `locks/<V>/` when missing and build the skills from it (D6)
  - verify: on a tree without `locks/2.3.0/`, `scripts/set-openspec-version.sh 2.3.0` creates it, and a second run
    leaves `git status` unchanged
- [x] 2.3 Update the OpenSpec version, Updating OpenSpec, and Building sections of `README.md` for the locks, and drop
  every hard-coded current version from it
  - verify: `grep -n '2\.3\.0' README.md` matches nothing, and the documented update commands run as written

## 3. Release tags

- [x] 3.1 Create `scripts/release-tag.sh` (D2)
  - verify: in a throwaway git repository it prints `V` with no tags, `V.1` with `V` on another commit, `V.2` with
    `V` and `V.1`, and reports "released" on a commit tagged `V.1`
- [x] 3.2 Make `scripts/publish.sh` take `TAG`, accept only `<OUT/version>` or `<OUT/version>.N`, and never change an
  existing release tag (D5)
  - verify: against a local `registry:2`, a second identical run succeeds without pushing, a tag held with another
    digest fails before any push and names the tag, and `latest` still moves only with `LATEST=1`

## 4. Migration

- [ ] 4.1 Create the GitHub Releases `2.2.0` on `493d125` and `2.3.0` on `137f1b5` with `gh release create` (Migration
  Plan)
  - verify: `gh release list` shows both, and `scripts/release-tag.sh` on `137f1b5` reports "released"

## 5. Manual publishing

- [x] 5.1 Split `publish.yml` into reusable `kit.yml` and `release.yml`, pin the runners, and record the release in
  `release.yml` (D3, D5, D9)
  - verify: `actionlint` passes and every third-party action is pinned by SHA
- [ ] 5.2 Move `main` to OpenSpec 2.4.0 with `scripts/set-openspec-version.sh 2.4.0` as one commit, then run
  `gh workflow run publish.yml --ref main -f latest=true` twice
  - verify: `tests/run.sh` passes before the commit; the first run publishes `2.4.0` and `latest` to both registries
    with the digest the `build` job recorded, plus its git tag and Release; the second run pushes nothing and succeeds
- [ ] 5.3 Run `publish.yml` on a branch identical to `main`
  - verify: `release` is rejected by the environment and no tag, git tag, or Release is created
- [x] 5.4 Update the Publishing section of `README.md`: publishing from `main` only, revision tags, immutable tags,
  git tags and Releases, and the semver caveat of `X.Y.Z.N`
  - verify: every published reference the README names passes `kit-tck validate`

## 6. Automatic updates

- [x] 6.1 Create `scripts/openspec-update-check.sh`, printing the version to move to, or nothing, from the npm JSON
  of D1, the current time, and the default version
  - verify: on fixture JSON with default 2.3.0 it prints 2.4.0 when 2.4.0 is 2 days and 2.4.1 3 hours old, 2.4.1
    when both are older than 24 hours, and nothing when only a newer pre-release exists or the newest eligible
    release is 2.3.0 or older
- [ ] 6.2 Create `.github/workflows/update.yml` with the `bump`, `advance-main`, `report`, and keepalive steps, daily
  and by hand (D3, D4, D7, D8)
  - verify: `actionlint` passes; a run by hand on `main` succeeds, and either changes nothing or moves `main` to the
    newest release and publishes it with `latest`
- [ ] 6.3 Run `update.yml` by hand twice on a test branch where `tests/build.sh` exits non-zero, then delete the
  branch and close the issue
  - verify: one issue for V names the build stage and has a comment from the second run; `main` and every registry
    tag are unchanged
- [ ] 6.4 Document the automatic updates in `README.md`: schedule, cooldown, what a failure issue means, and starting
  a run by hand
  - verify: the documented `gh workflow run update.yml` command starts a run
