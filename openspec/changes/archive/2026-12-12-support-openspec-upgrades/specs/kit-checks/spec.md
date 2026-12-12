# Spec Delta

## ADDED Requirements

### Requirement: Checks for a chosen OpenSpec version
The build stage SHALL build the artifact with the OpenSpec version given to the checks, or with the descriptor's
default when none is given, and the later stages SHALL check that artifact.

#### Scenario: Version other than the default
- **WHEN** the checks run with OpenSpec version X that is not the default
- **THEN** `openspec --version` in the checked images prints X

### Requirement: Out-of-date skill declarations
The build stage SHALL fail when the skills the descriptor declares differ from the skills the artifact ships, and SHALL
print both lists.

#### Scenario: Version with other skills
- **WHEN** the checks run with an OpenSpec version whose skills differ from the declared ones
- **THEN** the build stage fails and prints the declared and the shipped skills
