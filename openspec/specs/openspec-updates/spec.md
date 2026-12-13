# openspec-updates Specification

## Purpose

Keeps the published kit on OpenSpec's newest release without a maintainer: detects a release, moves the kit to it,
checks it, and publishes it, or reports why it could not.

## Requirements

### Requirement: Daily update check
Once a day, and when started by hand, an update run SHALL compare the newest eligible OpenSpec release with the
descriptor's default version on `main`, and move the kit only to a newer one.

#### Scenario: No newer release
- **WHEN** the newest eligible release equals the default version and that version is published
- **THEN** the run changes nothing and succeeds

### Requirement: Eligible release
The eligible releases SHALL be the OpenSpec versions of the form `X.Y.Z` published on npm at least 24 hours before
the run, whatever npm's dist-tags say.

#### Scenario: Newest release is fresh
- **WHEN** the default is 2.3.0, 2.4.0 was published 2 days and 2.4.1 3 hours before the run
- **THEN** the run moves the kit to 2.4.0, and a run a day later moves it to 2.4.1

#### Scenario: Pre-release
- **WHEN** a newer OpenSpec version exists only as a pre-release, such as `2.5.0-beta.1`
- **THEN** the run ignores it

### Requirement: Automatic move to a new release
An update run SHALL move `main` to a newer release as one commit that sets the default version, the skill
declarations, and the locked dependencies of that release, and only after the kit's checks pass on it.

#### Scenario: Release changes the skills
- **WHEN** the newer release adds a skill
- **THEN** the commit declares the new skill and the published release ships it

### Requirement: Automatic publication
After moving `main` to a new release, an update run SHALL publish it with the release's version as its tag and SHALL
move `latest` to it.

#### Scenario: Successful update
- **WHEN** an update run moves the kit to release V
- **THEN** both registries have `:V` and `latest` with the checked digest, and the repository has the git tag V

### Requirement: Resumed publication
An update run SHALL publish the default version on `main` when no publication of it exists.

#### Scenario: Earlier run stopped after its commit
- **WHEN** `main` records version V and no release of V is published
- **THEN** the next run publishes V without making a commit

### Requirement: Failure report
When an update run fails, it SHALL leave `main` on the old default if the kit's checks failed, and SHALL open, or
comment on, one open issue per OpenSpec version that names the failed stage.

#### Scenario: Release needs a newer Node.js
- **WHEN** the content stage fails for release V on two consecutive days
- **THEN** nothing is published, `main` keeps the old default, and one open issue for V names the content stage
