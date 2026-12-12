# Spec Delta

## ADDED Requirements

### Requirement: Documented OpenSpec upgrade
The repository SHALL document how to move the kit to a new OpenSpec release and how to check the result.

#### Scenario: Maintainer upgrades OpenSpec
- **WHEN** a maintainer follows the documented upgrade steps for a new OpenSpec release
- **THEN** the descriptor's default version and skill declarations match that release and the kit's checks pass
