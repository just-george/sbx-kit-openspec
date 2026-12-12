# kit-descriptor Specification

## Purpose

Defines the kit itself: a v3 mixin descriptor that `sbx` can apply to the sandbox of any built-in agent.

## Requirements

### Requirement: V3 mixin descriptor
The repository SHALL contain a kit descriptor with `schemaVersion: "3"` and `kind: mixin`, starting with the
`# syntax=docker/sandbox-kit:3` directive.

#### Scenario: Descriptor is accepted by sbx
- **WHEN** a user runs `sbx run <agent> --kit <path-to-this-repository>` for a built-in agent
- **THEN** the sandbox starts with the kit applied and no schema or version-compatibility error

### Requirement: Agent independence
The kit SHALL NOT depend on a specific agent and SHALL NOT replace the workload's entrypoint or command.

#### Scenario: Different agents
- **WHEN** the kit is applied to any supported built-in agent
- **THEN** that agent starts as it normally would, with the kit's additions present

### Requirement: Documented usage
The repository SHALL document the minimum `sbx` version, the command to apply the kit, how to build it with another
OpenSpec version, the supported platforms, and how to run the checks.

#### Scenario: New user follows the documentation
- **WHEN** a user follows the documented commands on a machine with a supported `sbx`
- **THEN** they obtain a sandbox with the kit applied

### Requirement: Documented OpenSpec upgrade
The repository SHALL document how to move the kit to a new OpenSpec release and how to check the result.

#### Scenario: Maintainer upgrades OpenSpec
- **WHEN** a maintainer follows the documented upgrade steps for a new OpenSpec release
- **THEN** the descriptor's default version and skill declarations match that release and the kit's checks pass

### Requirement: Kit source link
The descriptor's `sourceUrl` SHALL point to the repository that holds the kit's descriptor and recipe.

#### Scenario: Inspecting a published release
- **WHEN** a user inspects the descriptor of a published release
- **THEN** its `sourceUrl` leads to this kit's repository, not to OpenSpec's
