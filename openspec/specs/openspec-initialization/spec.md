# openspec-initialization Specification

## Purpose

Defines that a project gets OpenSpec initialized when a sandbox is created with the kit, without any user action.

## Requirements

### Requirement: Automatic project initialization
When a sandbox is created with the kit on a workspace without `openspec/`, the kit SHALL initialize OpenSpec there at
project scope before the agent starts.

#### Scenario: Project without OpenSpec
- **WHEN** a sandbox is created with the kit on a workspace without `openspec/`
- **THEN** the workspace has `openspec/` with `config.yaml`, `specs/`, and `changes/` when the agent starts

#### Scenario: No arguments needed
- **WHEN** the user runs `sbx run <agent> --kit <kit>` without kit arguments
- **THEN** initialization happens as above

### Requirement: Existing setup preserved
The kit SHALL NOT change a workspace that already has `openspec/`.

#### Scenario: Project already uses OpenSpec
- **WHEN** a sandbox is created with the kit on a workspace that has `openspec/`
- **THEN** no file in the workspace is created or modified by the kit

### Requirement: Only OpenSpec files written
Initialization SHALL write only `openspec/` into the workspace, owned by the agent user.

#### Scenario: Files after initialization
- **WHEN** the kit has initialized a workspace
- **THEN** `openspec/` is the only new path in the workspace and its files belong to the agent user, not root

### Requirement: Sandbox without a workspace
The kit SHALL let a sandbox without a workspace be created and SHALL initialize nothing in it.

#### Scenario: No workspace
- **WHEN** a sandbox is created with the kit without a workspace
- **THEN** creation succeeds

### Requirement: Initialization failure is visible
The kit SHALL fail sandbox creation with an error when initializing a workspace without `openspec/` fails.

#### Scenario: Init command fails
- **WHEN** `openspec init` exits with an error during sandbox creation
- **THEN** creation reports the failed initialization instead of producing a sandbox without `openspec/`
