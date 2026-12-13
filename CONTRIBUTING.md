# Contributing

This file is for working on the kit itself: how the OpenSpec version is pinned and updated, how to build and test the
kit, and how releases are published. For using the kit, see the [README](README.md).

## How the OpenSpec version is pinned

The OpenSpec version is fixed when the kit is built: the CLI and the skills always come from the same release.

- The version is the `default` of the `openspecVersion` argument in `openspec-mixin.yaml`.
- OpenSpec's npm dependencies are installed exactly as `locks/<version>/` records them for that release, so rebuilding
  a version does not pick up newer dependencies.
- The Node.js version follows the nixpkgs commit pinned in `openspec-mixin.dockerfile`.

To build the kit image with another release without changing the default:

```sh
docker buildx build -f openspec-mixin.yaml --build-arg openspecVersion=<version> -t <image> .
```

This works only if `locks/<version>/` exists and that release has the same skills as the default. To move the kit to
another release, update it instead.

## Updating OpenSpec by hand

```sh
scripts/set-openspec-version.sh <version>
tests/run.sh
```

The script:

1. records the release's dependency tree in `locks/<version>/`, unless that directory exists;
2. sets the default `openspecVersion`;
3. rewrites the skill entries between the `openspec skills` markers in `openspec-mixin.yaml` from the skills that
   release generates.

Do not edit that block or a lock by hand, and commit the lock together with the descriptor. Running the script again
with the same version changes nothing; to resolve a version's dependencies again, delete its `locks/<version>/` first.
The script needs Docker with Buildx and access to `registry.npmjs.org`.

If `tests/content.sh` fails because the release needs a newer Node.js, bump the nixpkgs commit in
`openspec-mixin.dockerfile` and run the checks again.

## Automatic updates

The **Update OpenSpec** workflow (`.github/workflows/update.yml`) runs every day at 04:17 UTC:

```
newest npm release X.Y.Z, published at least 24 hours ago
   |
   +-- not newer than the default openspecVersion --> nothing to do
   |
   v
scripts/set-openspec-version.sh on the branch openspec-update
   |
   v
checks --(fail)--> open or comment on the issue "OpenSpec <version> update failed"
   |
   v
fast-forward main --> publish the release and move latest --> close the issue
```

- Only releases of the form `X.Y.Z` count; pre-releases and npm's dist-tags play no part. The 24 hours give a broken
  release time to be withdrawn.
- When the default has no release yet, for example because an earlier run stopped after moving `main`, the run
  publishes the default instead.
- A failed run publishes nothing that its checks did not pass. The issue names the failed jobs and steps, and the next
  run tries again.
- If `main` moved meanwhile and the push was rejected, the next run starts afresh. Other failures, such as a release
  that needs a newer Node.js, need a fix on `main`.

To run it at once instead of waiting for the schedule: **Actions → Update OpenSpec → Run workflow**, or

```sh
gh workflow run update.yml --ref main
```

On any other ref the workflow builds and checks the same way, but neither moves `main` nor publishes.

## Building from a checkout

`sbx` builds the kit from this directory on demand. The build needs access to:

- `github.com` (nixpkgs);
- `cache.nixos.org` (Nix binary cache);
- `registry.npmjs.org`.

If the build fails because the builder cannot export OCI (a Buildx builder with the `docker` driver), set
`SBX_KIT_BUILDER=sandbox` or use a `docker-container` builder.

## Tests

```sh
tests/run.sh
```

Runs on plain Docker with Buildx, without `sbx`, and needs `jq` and `curl`. It runs three stages in order and stops at
the first failure:

- `tests/build.sh` builds the kit through the kit frontend into an OCI layout for linux/amd64 and linux/arm64,
  validates it with `kit-tck`, and checks each platform's ENV, overlay paths, and skills against the descriptor;
- `tests/content.sh` runs the CLI from the host platform's overlay over a pinned `docker.io/sbx/claude` and over an
  Alpine image with its own Node.js, without network;
- `tests/hook.sh` runs the init hook from the descriptor against empty, initialized, missing, and unwritable
  workspaces.

Every tool, `kit-tck` included, is pinned in `scripts/tools.sh`.

Useful variables:

- `OUT`: the directory the stages hand off through. `tests/run.sh` uses a temporary one unless `OUT` is set; an `OUT`
  you give must be empty and is kept, so the later stages can be run again on the same build:

  ```sh
  mkdir /tmp/kit
  OUT=/tmp/kit tests/build.sh   # build once
  OUT=/tmp/kit tests/hook.sh    # check that build, without rebuilding
  ```

- `PLATFORMS`: building both platforms takes longer; for a faster local run, build only the host's platform, for
  example `PLATFORMS=linux/amd64 tests/run.sh`.
- `OPENSPEC_VERSION`: the checks build the default `openspecVersion` unless it is set, for example
  `OPENSPEC_VERSION=2.4.1 tests/run.sh`. The build stage fails when that release's skills differ from the ones the
  descriptor declares, printing both lists; run `scripts/set-openspec-version.sh` to move the kit to it instead.

## Publishing

Releases are published by the **Publish** workflow (`.github/workflows/publish.yml`), started by hand on `main`:
**Actions → Publish → Run workflow**, or

```sh
gh workflow run publish.yml --ref main
```

- It publishes the default `openspecVersion` on `main` under the next release tag that `scripts/release-tag.sh` gives
  the commit: `X.Y.Z` when that version has no release yet, else one revision above the highest.
- A commit that is already released publishes nothing, and a run on any other ref, a release tag included, fails.
- The `latest` input also moves `latest` to the release.
- Once every registry holds the release, the workflow creates the git tag and the GitHub Release of that name on the
  commit.

What makes a release safe:

- The workflow builds the kit once, runs the content and init-hook stages on an amd64 and an arm64 runner, and only then
  pushes the built OCI layout unchanged with `scripts/publish.sh`.
- Every pushed tag must have the digest of the checked layout, which the `build` job records in its summary, and pass
  `kit-tck validate`; a failed check publishes nothing.
- A release tag that a registry already holds is never pushed again. With the checked digest it is left as it is, so a
  failed run can be rerun; with another digest the run fails before it pushes anything.

### Running `scripts/publish.sh` locally

The script also runs against a registry you are logged in to, for example a throwaway `registry:2` on localhost,
which it reaches over plain HTTP:

```sh
OUT=/tmp/kit tests/build.sh
OUT=/tmp/kit TAG=2.4.0.1 scripts/publish.sh localhost:5000/sbx-kit-openspec   # LATEST=1 also tags latest
```

## One-time setup

### The `release` environment

The `publish` job runs in the environment `release`. Create it with deployment branches limited to `main`, so a run on
any other branch publishes nothing.

### GHCR

Nothing more is needed: the first run creates the package, public like this repository.

### Docker Hub (optional)

Without the variable `DOCKERHUB_IMAGE`, releases go to GHCR only. To publish to Docker Hub as well:

1. Create the public repository `<user>/sbx-kit-openspec`.
2. In the environment `release`, set the variable `DOCKERHUB_IMAGE` (`docker.io/<user>/sbx-kit-openspec`) and the
   secrets `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN` (a Docker Hub access token with read and write access).
3. Fill in the repository's description and overview by hand: Docker Hub reads neither from the image. Use the texts
   below; they name no version, so they need no update on a release.

**Short description:**

```text
Docker Sandboxes (sbx) kit: OpenSpec CLI, skills and project init for any agent
```

**Overview** (replace `<user>` with the Docker Hub user):

````markdown
# sbx-kit-openspec

A [Docker Sandboxes](https://docs.docker.com/ai/sandboxes/) kit that gives any built-in agent a ready
[OpenSpec](https://github.com/Fission-AI/OpenSpec) setup: the `openspec` CLI, the OpenSpec skills, and `openspec/`
initialized in the project when the sandbox is created.

> This is an `sbx` kit, not a container image: use it with `sbx run --kit`, not `docker run`.

## Quick start

Requires `sbx` v0.45 or later.

```sh
sbx run claude --kit docker.io/<user>/sbx-kit-openspec:latest .
```

## Tags

| Tag       | What it is                                         |
|-----------|----------------------------------------------------|
| `X.Y.Z`   | the first kit release with OpenSpec `X.Y.Z`; never changes |
| `X.Y.Z.N` | a later kit release with the same OpenSpec; never changes  |
| `latest`  | the newest release, updated automatically          |

Platforms: linux/amd64, linux/arm64.

## More

Source, documentation, and issues: https://github.com/just-george/sbx-kit-openspec

Also published as `ghcr.io/just-george/sbx-kit-openspec`. License: MIT.
````
