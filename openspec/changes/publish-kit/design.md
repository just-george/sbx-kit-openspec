# Design

## Context

- A push can drop the manifest annotations that carry the descriptor (kit spec), so only `kit-tck validate <ref>` on
  the registry shows that a release is a kit.
- `sbx` takes a version-like tag as the version of the kit's `provides`, so the tag must be `OUT/version`.
- A digest covers the manifests and their annotations: a ref with the layout's index digest is the checked artifact.
- Docker Buildx cannot push an existing OCI layout.
- The repository will be public on GitHub, so its arm64 runners (`ubuntu-24.04-arm`) are free; it is not there yet,
  and the image names are not chosen.

## Decisions

**D1.** `workflow_dispatch` with one boolean input `latest` publishes the default `openspecVersion` at the chosen ref.
A version input was rejected: it would publish content that no commit describes.

**D2.** Three jobs: `build` runs `tests/build.sh` and uploads `OUT`; `check`, a matrix over `ubuntu-latest` and
`ubuntu-24.04-arm`, downloads it and runs `tests/content.sh` and `tests/hook.sh` as separate steps; `publish` needs
`check`, downloads `OUT`, logs in, and runs `scripts/publish.sh`. One job was rejected: arm64 would stay unrun.

**D3.** `scripts/publish.sh <image>...` copies `OUT/layout` to `<image>:<OUT/version>`, and to `<image>:latest` with
`LATEST=1`, by the copy tool (D4); every ref must have the layout's index digest and pass `kit-tck validate`, or the
script names it and fails. Inline workflow shell was rejected: it could not run locally.

**D4.** Tool pins move from `tests/lib.sh` to `scripts/tools.sh`, sourced by the stages and by `scripts/publish.sh`; its
helpers report errors themselves instead of the stages' `fail`. `scripts/` sourcing `tests/` was rejected as inverted.

**D5.** The copy tool is `regctl image copy ocidir://...`. In a spike against `registry:2`, it and `oras cp` kept the
layout's index digest and passed `kit-tck validate`; `crane push --index` wraps the layout's index, changing the digest.
`regctl` won over `oras` as a single binary with `image digest` built in.

**D6.** The image is `sbx-kit-openspec`: the `sbx-kit-` prefix marks a kit in a shared namespace, per Docker's kit
naming; `openspec-mixin` was rejected, since `-mixin` there names a workload's sibling. GHCR is always used, as
`ghcr.io/<owner, lowercased>/sbx-kit-openspec` with `GITHUB_TOKEN`; Docker Hub only when the variable `DOCKERHUB_IMAGE`
is set, with secrets `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN`, so a Docker Hub name needs no code change.

**D7.** Actions are pinned by commit SHA, permissions are `contents: read` and `packages: write`, and a `concurrency`
group queues runs; cancelling a running publication could leave the registries half-updated.

**D8.** `publish` runs in the environment `release`, limited to `main` and tags, which holds the Docker Hub variable and
secrets. Repository-level secrets and an unrestricted job were rejected: a run on any branch could publish.

## Risks / Trade-offs

- [One registry fails after the other succeeded] → The run fails; a rerun republishes the same tags from the same ref.
- [Republishing a version overwrites its tag] → Accepted until revision tags are needed.
