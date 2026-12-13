# Spec Delta

## MODIFIED Requirements

### Requirement: Version-tagged releases
Each published release SHALL be tagged with the OpenSpec version the kit was built with, as `X.Y.Z` for the first
release of that version and `X.Y.Z.N`, N counting from 1, for each later one.

#### Scenario: Running a published release
- **WHEN** a user runs `sbx run <agent> --kit <image>:<version>` for a published version
- **THEN** the sandbox has OpenSpec `<version>` and its skills, without the user building anything

#### Scenario: Kit fix on a published version
- **WHEN** `2.3.0` and `2.3.0.1` are published and a fix to the kit, still on OpenSpec 2.3.0, is published
- **THEN** it is tagged `2.3.0.2`

### Requirement: Manually started publishing
A maintainer SHALL be able to start a publication from GitHub on `main`, and it SHALL release the OpenSpec version
that the descriptor records there, unless the commit is already released.

#### Scenario: Republishing an older version
- **WHEN** a maintainer starts a publication on an older release's git tag
- **THEN** nothing is published and the publication is reported as failed, since released tags never change

#### Scenario: Commit already released
- **WHEN** a publication is started on a `main` commit that carries a release tag
- **THEN** nothing is pushed and the publication succeeds

#### Scenario: Another branch
- **WHEN** a publication is started on any ref other than `main` whose checks pass
- **THEN** nothing is published and the publication is reported as failed

### Requirement: Latest tag on request
The `latest` tag SHALL move to a manually started release only when the maintainer requests it when starting the
publication.

#### Scenario: Latest not requested
- **WHEN** a publication is started without requesting `latest`
- **THEN** `latest` refers to whatever it referred to before

## ADDED Requirements

### Requirement: Immutable release tags
A publication SHALL NOT change a release tag that already exists in a registry; only `latest` moves.

#### Scenario: Tag exists with another digest
- **WHEN** a publication would push a release tag that a registry already holds with another digest
- **THEN** that tag is unchanged and the publication is reported as failed, naming it

### Requirement: Release record in the repository
Each publication SHALL create a git tag and a GitHub Release named like its release tag, on the commit it built,
after every registry holds the release.

#### Scenario: Looking up a release's source
- **WHEN** a user looks up the commit of the published `2.3.0.1`
- **THEN** the git tag `2.3.0.1` points to the commit the release was built from
