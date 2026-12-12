# Tasks

## 1. Tools

- [x] 1.1 Move the `kit-tck` pin and `ensure_tck` from `tests/lib.sh` to `scripts/tools.sh` (D4)
  - verify: `tests/run.sh` passes and `tests/lib.sh` no longer holds a version or checksum
- [x] 1.2 Spike D5: copy `OUT/layout` from `tests/build.sh` to a local `registry:2` with `regctl`, `crane`, and `oras`;
  record the choice and the results in D5
  - verify: with the chosen tool the pushed index digest equals the layout's and `kit-tck validate` passes on the ref
- [x] 1.3 Pin the chosen tool in `scripts/tools.sh` with a download helper like `ensure_tck` (D4)
  - verify: on an empty cache it yields an executable; with a wrong checksum it fails

## 2. Publish script

- [x] 2.1 Create `scripts/publish.sh` (D3)
  - verify: against a local `registry:2` it creates `<image>:<version>` with the layout's digest, and `:latest` only
    with `LATEST=1`; a ref that cannot be pushed makes it exit non-zero and name that ref

## 3. Descriptor

- [x] 3.1 Set `sourceUrl` in `openspec-mixin.yaml` to this repository's GitHub URL once it exists
  - verify: `OUT/descriptor.json` from `tests/build.sh` has the URL, and `tests/run.sh` passes

## 4. Publish workflow

- [x] 4.1 Create `.github/workflows/publish.yml` (D1, D2, D6-D8)
  - verify: `actionlint` passes and every third-party action is pinned by SHA
- [x] 4.2 Run the workflow with `gh workflow run publish.yml --ref main`, without `latest` and `DOCKERHUB_IMAGE`
  - verify: `gh run view` shows both `check` jobs passed, each naming its own platform; GHCR has the version tag with
    the digest the `build` job recorded, and no `latest`
- [x] 4.3 Once Docker Hub is configured (5.1), run the workflow with `-f latest=true`
  - verify: both registries have the version tag and `latest` with one digest, and `kit-tck validate` passes on each
    from outside CI
- [ ] 4.4 Push a branch with a removed skill entry and run the workflow on it
  - verify: the `build` job fails with the build stage named, `publish` does not run, and no tag changed
- [ ] 4.5 Once the environment `release` exists (5.1), run the workflow on a branch identical to `main`
  - verify: `check` passes, `publish` is rejected by the environment, and no tag changed

## 5. Documentation

- [ ] 5.1 Document in `README.md` running a published release by tag from GHCR and Docker Hub, publishing (Run
  workflow, `latest`, an older version from its tag), and the maintainer setup: the environment `release` (D8) with
  `DOCKERHUB_IMAGE`, `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN`, and the Docker Hub short description and overview
  - verify: every documented published reference passes `kit-tck validate`
