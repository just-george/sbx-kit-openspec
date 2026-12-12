# openspec-mixin

A [Docker Sandboxes](https://docs.docker.com/ai/sandboxes/) (`sbx`) kit that gives the sandbox of any built-in agent a
ready [OpenSpec](https://github.com/Fission-AI/OpenSpec) setup:

- the `openspec` CLI, with its own Node.js, on `PATH`;
- the OpenSpec skills (`openspec-propose`, `openspec-apply-change`, ...) exposed to the agent;
- OpenSpec initialized in the project when the sandbox is created.

It is a v3 mixin and needs `sbx` v0.45 or later.

## Usage

```sh
sbx run <agent> --kit <path-to-this-repository> <project>
```

For example, `sbx run claude --kit ~/src/openspec-sbx-kit .`. No kit arguments are needed.

When the sandbox is created and the project has no `openspec/`, the kit runs
`openspec init --tools none --scope project` there. This writes only `openspec/` into the project, owned by the agent
user. A project that already has `openspec/` is left unchanged. The skills are not written into the project; they come
from the kit.

The kit asks for no network access in the sandbox, and OpenSpec telemetry is off (`OPENSPEC_TELEMETRY=0`).

If the project already has its own `openspec-*` skills in an agent directory (for example `.claude/skills/`), the agent
sees them next to the kit's skills; which copy it uses is up to the agent.

## OpenSpec version

The OpenSpec version is fixed when the kit is built: the CLI and the skills always come from the same release. It is set
by the `openspecVersion` argument in `openspec-mixin.yaml` (default `2.2.0`). To move the kit to another release,
see [Updating OpenSpec](#updating-openspec). To build the kit image with another release without changing the
default, which works only if that release has the same skills as the default:

```sh
docker buildx build -f openspec-mixin.yaml --build-arg openspecVersion=<version> -t <image> .
```

The Node.js version follows the nixpkgs commit pinned in `openspec-mixin.dockerfile`.

## Updating OpenSpec

```sh
scripts/set-openspec-version.sh <version>
tests/run.sh
```

The script sets the default `openspecVersion` and rewrites the skill entries between the `openspec skills` markers in
`openspec-mixin.yaml` from the skills that release generates; do not edit that block by hand. It needs Docker with
Buildx and access to `registry.npmjs.org`, and running it again with the same version changes nothing.

If `tests/content.sh` fails because the release needs a newer Node.js, bump the nixpkgs commit in
`openspec-mixin.dockerfile` and run the checks again.

## Platforms and size

Linux on amd64 and arm64. Node.js comes from Nix with its own C library, so the kit does not depend on the agent image's
distribution or packages. The kit's content is about 210 MB uncompressed, most of it Node.js and its libraries.

## Building

`sbx` builds the kit from this directory on demand. The build needs access to `github.com` (nixpkgs), `cache.nixos.org`
(Nix binary cache), and `registry.npmjs.org`.

If the build fails because the builder cannot export OCI (a Buildx builder with the `docker` driver), set
`SBX_KIT_BUILDER=sandbox` or use a `docker-container` builder.

## Tests

```sh
tests/run.sh
```

Runs on plain Docker with Buildx, without `sbx`; needs `jq` and `curl`. It runs three stages in order and stops at the
first failure:

- `tests/build.sh` builds the kit through the kit frontend into an OCI layout for linux/amd64 and linux/arm64,
  validates it with `kit-tck`, and checks each platform's ENV, overlay paths, and skills against the descriptor;
- `tests/content.sh` runs the CLI from the host platform's overlay over a pinned `docker.io/sbx/claude` and over an
  Alpine image with its own Node.js, without network;
- `tests/hook.sh` runs the init hook from the descriptor against empty, initialized, missing, and unwritable
  workspaces.

The stages hand off through the directory `OUT`. `tests/run.sh` uses a temporary one unless `OUT` is set; an `OUT`
you give must be empty and is kept, so the later stages can be run again on the same build:

```sh
mkdir /tmp/kit
OUT=/tmp/kit tests/build.sh   # build once
OUT=/tmp/kit tests/hook.sh    # check that build, without rebuilding
```

Building both platforms takes longer; for a faster local run, set `PLATFORMS` to the host's platform only, for
example `PLATFORMS=linux/amd64 tests/run.sh`.

The checks build the default `openspecVersion` unless `OPENSPEC_VERSION` is set, for example
`OPENSPEC_VERSION=2.4.1 tests/run.sh`. The build stage fails when that release's skills differ from the ones the
descriptor declares, printing both lists; run `scripts/set-openspec-version.sh` to move the kit to it instead.
