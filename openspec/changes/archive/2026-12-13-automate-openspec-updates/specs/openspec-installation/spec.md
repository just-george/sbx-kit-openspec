# Spec Delta

## ADDED Requirements

### Requirement: Locked dependencies
The kit SHALL install OpenSpec's npm dependencies exactly as a lockfile recorded in the repository for that OpenSpec
version, and its build SHALL fail when no such lockfile exists.

#### Scenario: Dependency released after the lock
- **WHEN** a dependency of OpenSpec publishes a new version that its range allows, and the kit is built again
- **THEN** the kit contains the locked version

#### Scenario: Version without a lockfile
- **WHEN** the kit is built with an OpenSpec version the repository has no lockfile for
- **THEN** the build fails and names the version
