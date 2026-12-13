# openspec-installation Specification

## Purpose

Defines that a sandbox created with the kit has a working OpenSpec CLI of the kit's OpenSpec version, whatever the
agent image is, without installing anything at sandbox creation.

## Requirements

### Requirement: OpenSpec CLI available
A sandbox created with the kit SHALL have the `openspec` command on `PATH` for the agent user, printing the kit's
OpenSpec version for `openspec --version`.

#### Scenario: Fresh sandbox
- **WHEN** a sandbox is created with the kit and the agent runs `openspec --version`
- **THEN** the command succeeds and prints the kit's OpenSpec version

### Requirement: Independent of the agent image
The `openspec` CLI SHALL run with a Node.js shipped in the kit and SHALL NOT depend on the agent image's
distribution, package manager, C library, or Node.js.

#### Scenario: Image without Node.js
- **WHEN** the agent image has no Node.js
- **THEN** `openspec` works

#### Scenario: Other distribution with its own Node.js
- **WHEN** the kit is placed on a non-Debian image, such as Alpine, that has its own `node` on `PATH`
- **THEN** `openspec` works and the image's `node` is unchanged

### Requirement: OpenSpec version fixed at build
The kit SHALL have one OpenSpec version, chosen when the kit is built, with a pinned default.

#### Scenario: Build with another version
- **WHEN** the kit is built with another OpenSpec version
- **THEN** sandboxes created with it have that version

### Requirement: No network access
The kit SHALL NOT request network access for the sandbox.

#### Scenario: Sandbox creation and runtime
- **WHEN** a sandbox is created with the kit and runs
- **THEN** the kit adds no host to the sandbox network policy

### Requirement: Telemetry off
The kit SHALL disable OpenSpec usage telemetry for the agent user.

#### Scenario: Agent runs openspec
- **WHEN** the agent runs an `openspec` command in a sandbox created with the kit
- **THEN** OpenSpec telemetry is disabled

### Requirement: Agent awareness
The kit SHALL tell the agent through agent context that the `openspec` CLI is installed, that the project uses
OpenSpec in `openspec/`, and that the `openspec-*` skills drive the workflow.

#### Scenario: Agent session starts
- **WHEN** the agent session starts in a sandbox created with the kit
- **THEN** the agent's context states these three facts

### Requirement: Locked dependencies
The kit SHALL install OpenSpec's npm dependencies exactly as a lockfile recorded in the repository for that OpenSpec
version, and its build SHALL fail when no such lockfile exists.

#### Scenario: Dependency released after the lock
- **WHEN** a dependency of OpenSpec publishes a new version that its range allows, and the kit is built again
- **THEN** the kit contains the locked version

#### Scenario: Version without a lockfile
- **WHEN** the kit is built with an OpenSpec version the repository has no lockfile for
- **THEN** the build fails and names the version
