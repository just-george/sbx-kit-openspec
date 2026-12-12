# Spec Delta

## ADDED Requirements

### Requirement: Generated skill declarations
One command SHALL set the kit's default OpenSpec version and replace the descriptor's skill declarations with exactly
the skills that version generates.

#### Scenario: Release adds and removes skills
- **WHEN** a maintainer runs the command with a release that adds one skill and drops another
- **THEN** the declarations include the added skill and no longer include the dropped one

#### Scenario: Same version again
- **WHEN** the command is run again with the current default version
- **THEN** the descriptor is unchanged
