# sbx-kit-openspec

[![Release][release-badge]][releases]
[![Update OpenSpec][update-badge]][update-workflow]
[![License: MIT][license-badge]](LICENSE)

A [Docker Sandboxes](https://docs.docker.com/ai/sandboxes/) (`sbx`) kit that gives the sandbox of any built-in agent a
ready [OpenSpec](https://github.com/Fission-AI/OpenSpec) setup.

## What you get

- the `openspec` CLI, with its own Node.js, on `PATH`;
- the OpenSpec skills (`openspec-propose`, `openspec-apply-change`, ...) exposed to the agent;
- OpenSpec initialized in the project when the sandbox is created.

## Quick start

Requires `sbx` v0.45 or later. No kit arguments are needed:

```sh
sbx run claude --kit ghcr.io/just-george/sbx-kit-openspec:latest .
```

Any other built-in agent works the same way: `sbx run <agent> --kit <kit> <project>`. The kit is published to two
registries:

- `ghcr.io/just-george/sbx-kit-openspec`
- `docker.io/justgeorge/sbx-kit-openspec`

Inside the sandbox, `openspec --version` shows the OpenSpec release the kit carries.

## Versions and tags

Each release carries exactly one OpenSpec release; the CLI and the skills always come from it.

| Tag       | What it is                                         | Changes?                    |
|-----------|----------------------------------------------------|-----------------------------|
| `X.Y.Z`   | the first kit release with OpenSpec `X.Y.Z`        | never                       |
| `X.Y.Z.N` | a later kit release (a fix) with the same OpenSpec | never                       |
| `latest`  | the newest release                                 | with every automatic update |

New OpenSpec releases are picked up automatically by a daily check, once they have been on npm for at least a day.
Revision tags (`X.Y.Z.N`) are not semver: a tool that expects semver tags may reject or skip them. All releases are
listed on the [Releases][releases] page.

## What the kit does in the sandbox

- **Initializes OpenSpec.** When the sandbox is created and the project has no `openspec/`, the kit runs
  `openspec init --tools none --scope project`. This writes only `openspec/` into the project, owned by the agent user;
  commit it like any other project file. A project that already has `openspec/` is left unchanged.
- **Brings the skills itself.** The skills are not written into the project; they come from the kit. If the project
  has its own `openspec-*` skills in an agent directory (for example `.claude/skills/`), the agent sees both copies, and
  which one it uses is up to the agent.
- **Stays offline.** The kit asks for no network access in the sandbox, and OpenSpec telemetry is off
  (`OPENSPEC_TELEMETRY=0`).
- **Works on any agent image.** Linux on amd64 and arm64. Node.js comes from Nix with its own C library, so the kit
  does not depend on the agent image's distribution or packages. The kit's content is about 210 MB uncompressed, most of
  it Node.js and its libraries.

## Using a local checkout

`sbx` can build the kit from a checkout of this repository on demand:

```sh
sbx run <agent> --kit <path-to-this-repository> <project>
```

See [Building from a checkout](CONTRIBUTING.md#building-from-a-checkout) for what the build needs.

## Contributing

Updating OpenSpec, the tests, and publishing releases are described in [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)

[releases]: https://github.com/just-george/sbx-kit-openspec/releases
[release-badge]: https://img.shields.io/github/v/release/just-george/sbx-kit-openspec
[update-workflow]: https://github.com/just-george/sbx-kit-openspec/actions/workflows/update.yml
[update-badge]: https://github.com/just-george/sbx-kit-openspec/actions/workflows/update.yml/badge.svg
[license-badge]: https://img.shields.io/badge/license-MIT-blue
