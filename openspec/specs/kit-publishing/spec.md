# kit-publishing Specification

## Purpose

Defines how kit releases are published to container registries, tagged, checked, and validated, and how users run one.

## Requirements

### Requirement: Version-tagged releases
Each published release SHALL be tagged with the OpenSpec version the kit was built with.

#### Scenario: Running a published release
- **WHEN** a user runs `sbx run <agent> --kit <image>:<version>` for a published version
- **THEN** the sandbox has OpenSpec `<version>` and its skills, without the user building anything

### Requirement: Two-platform releases
Each published release SHALL contain images for linux/amd64 and linux/arm64 under one tag.

#### Scenario: Hosts of both platforms
- **WHEN** the same release tag is run on an amd64 and on an arm64 Linux host
- **THEN** each host gets the image of its own platform

### Requirement: Manually started publishing
A maintainer SHALL be able to start a publication from GitHub on `main` or a tag, and it SHALL release the OpenSpec
version that the descriptor records at that ref.

#### Scenario: Republishing an older version
- **WHEN** a maintainer starts a publication on an older tag whose descriptor records version W
- **THEN** the release tagged W is published from that tag

#### Scenario: Another branch
- **WHEN** a publication is started on a branch other than `main` whose checks pass
- **THEN** nothing is published and the publication is reported as failed

### Requirement: Latest tag on request
The `latest` tag SHALL move to a release only when the maintainer requests it when starting the publication.

#### Scenario: Latest not requested
- **WHEN** a publication is started without requesting `latest`
- **THEN** `latest` refers to whatever it referred to before

### Requirement: Checks before publishing
A publication SHALL run the kit's checks and SHALL publish nothing when they fail.

#### Scenario: Checks fail
- **WHEN** the kit's checks fail during a publication
- **THEN** no tag in any registry is created or changed and the publication is reported as failed

### Requirement: Run-time checks on both platforms
Before publishing, a publication SHALL run the kit's run-time checks on a linux/amd64 and on a linux/arm64 host.

#### Scenario: arm64 run-time check fails
- **WHEN** the run-time checks pass on amd64 and fail on arm64
- **THEN** nothing is published and the failure names the arm64 platform

### Requirement: Published artifact is the checked artifact
A publication SHALL push the artifact its checks ran on without rebuilding it, and every pushed reference SHALL have
that artifact's digest.

#### Scenario: Digest differs
- **WHEN** a pushed reference resolves to a digest other than the checked artifact's
- **THEN** the publication is reported as failed and names that reference

### Requirement: Validation after publishing
Every reference a publication pushes SHALL be validated as a kit when read back from the registry.

#### Scenario: Registry drops the kit descriptor
- **WHEN** a pushed image is not recognized as a valid kit when read back from the registry
- **THEN** the publication is reported as failed and names that reference

### Requirement: Registries
Releases SHALL be published to GitHub Container Registry, and also to Docker Hub when a Docker Hub image name is
configured for the repository.

#### Scenario: Docker Hub not configured
- **WHEN** a publication runs without a configured Docker Hub image name
- **THEN** the release is published to GitHub Container Registry only and the publication succeeds

#### Scenario: Docker Hub configured
- **WHEN** a publication runs with a configured Docker Hub image name
- **THEN** the same release is published under the same tags in both registries

### Requirement: Documented use of published releases
The repository SHALL document how to run a published release and choose its version, how to publish, and the
one-time setup a maintainer needs before publishing.

#### Scenario: User follows the documentation
- **WHEN** a user follows the documented command with a published version
- **THEN** they obtain a sandbox with that release applied
