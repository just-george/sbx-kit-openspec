# kit-checks Specification

## Purpose

Defines how the kit's automated checks are structured and run, so that the checked artifact is the one that is used.

## Requirements

### Requirement: Checks on a built artifact
The run-time check stages SHALL check a kit artifact built earlier, without rebuilding or changing it.

#### Scenario: Checking a kept artifact
- **WHEN** the kit is built once into an artifact with digest D and the run-time stages run on it
- **THEN** they check that artifact and it still has digest D afterwards

#### Scenario: Artifact missing
- **WHEN** a run-time stage is run without a built artifact
- **THEN** it fails and says that the artifact is missing

### Requirement: Stages run separately
The checks SHALL consist of a build, a content, and an init-hook stage, each of which can be run on its own.

#### Scenario: Running one stage
- **WHEN** a maintainer runs only the init-hook stage on a built artifact
- **THEN** only the init-hook checks run

### Requirement: Single entry point
One entry point SHALL build the kit and run all stages in order, stopping at the first failure.

#### Scenario: Early stage fails
- **WHEN** the entry point runs and a content check fails
- **THEN** the init-hook stage does not run and the entry point exits non-zero

### Requirement: Failure names its stage
A failing check SHALL report the stage and the check that failed.

#### Scenario: Content check fails
- **WHEN** a content check fails
- **THEN** the output names the content stage and that check

### Requirement: Two-platform artifact
By default the build stage SHALL produce one artifact with linux/amd64 and linux/arm64 images and statically check
each of them.

#### Scenario: Narrowed local build
- **WHEN** a maintainer narrows the build to the host platform
- **THEN** the artifact contains only that platform and all stages still run on it

### Requirement: Run-time checks on the host platform
The run-time stages SHALL check the image of the host's platform from the artifact and fail when it is missing.

#### Scenario: Host platform not built
- **WHEN** the run-time stages run on an arm64 host with an artifact built for linux/amd64 only
- **THEN** they fail and name the missing platform

### Requirement: Reproducible inputs
The images the checks run the kit on SHALL be pinned by digest.

#### Scenario: Agent image updated upstream
- **WHEN** a new agent image is published under the same tag
- **THEN** the checks keep using the pinned image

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
