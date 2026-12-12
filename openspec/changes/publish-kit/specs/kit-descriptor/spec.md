# Spec Delta

## ADDED Requirements

### Requirement: Kit source link
The descriptor's `sourceUrl` SHALL point to the repository that holds the kit's descriptor and recipe.

#### Scenario: Inspecting a published release
- **WHEN** a user inspects the descriptor of a published release
- **THEN** its `sourceUrl` leads to this kit's repository, not to OpenSpec's
