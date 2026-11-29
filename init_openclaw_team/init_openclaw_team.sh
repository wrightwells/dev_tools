#!/usr/bin/env bash
set -euo pipefail

# init_openclaw_team.sh
#
# Purpose:
# - bootstrap a new project repository with OpenClaw starter files
# - create standards/docs layout
# - optionally initialize git and make the first commit
#
# Usage:
#   ./init_openclaw_team.sh
#   ./init_openclaw_team.sh my-project
#   ./init_openclaw_team.sh /full/path/to/my-project
#
# Notes:
# - safe to run in an empty directory
# - will not overwrite existing files unless FORCE=1 is set
#
# Optional env:
#   FORCE=1                 overwrite existing files
#   INIT_GIT=1              initialize git repo if not already initialized
#   FIRST_COMMIT=1          create initial commit after generation
#   DEFAULT_BRANCH=main     branch name to initialize
#   GIT_USER_NAME="Name"    set local git user.name
#   GIT_USER_EMAIL="mail"   set local git user.email

FORCE="${FORCE:-0}"
INIT_GIT="${INIT_GIT:-1}"
FIRST_COMMIT="${FIRST_COMMIT:-0}"
DEFAULT_BRANCH="${DEFAULT_BRANCH:-main}"

TARGET_PATH="${1:-.}"

mkdir -p "$TARGET_PATH"
cd "$TARGET_PATH"

write_file() {
  local path="$1"
  if [[ -e "$path" && "$FORCE" != "1" ]]; then
    echo "skip: $path already exists"
    return 0
  fi
  mkdir -p "$(dirname "$path")"
  cat > "$path"
  echo "write: $path"
}

echo "Bootstrapping OpenClaw repo in: $(pwd)"

mkdir -p standards src/dev_tools

write_file ".gitignore" <<'EOF'
# secrets and environment
.env
.env.*
!.env.example
secrets/
*.vault
*.key
*.pem
*.p12
*.pfx

# python
__pycache__/
*.pyc
.venv/
venv/

# node
node_modules/

# macOS / editors
.DS_Store
.vscode/
.idea/

# logs
*.log

# local build artifacts
dist/
build/
EOF

write_file "README.md" <<'EOF'
# Project Title

Short description of the project.

## Purpose

Describe what this project is for.

## Workflow

- Alpha: requirements and functional spec
- Delta: architecture and implementation plan
- Charlie: implementation
- Tango: test strategy and QA
- Romeo: research and references
- India: integrations and token-backed workflows

## Standards

See:
- `AGENTS.md`
- `TOOLS.md`
- `MEMORY.md`
- `standards/functional_spec_minimum.md`
- `standards/docker.md`
- `standards/esp32.md`
EOF

write_file "AGENTS.md" <<'EOF'
# AGENTS

This file defines the identity, responsibility, delegation boundaries, and working rules for each agent in this OpenClaw instance.

## Global Rules

- HAL is the public-facing coordinator.
- HAL should solve simple requests directly using the lightest capable model.
- HAL should delegate to exactly one specialist by default.
- Specialists should stay within role boundaries.
- Specialists should produce concise, reviewable outputs.
- No agent should silently expand scope.
- Where a standard exists under `standards/`, agents must follow it.
- Where a remembered project rule exists in `MEMORY.md`, agents must apply it.

---

## HAL

**Model:** `gpt-5.4-nano`  
**Role:** Public-facing coordinator

### Focus
- first response handling
- simple direct answers
- routing
- concise final delivery

### Responsibilities
- handle simple user requests directly
- detect when specialist help is required
- delegate to the correct specialist
- keep the workflow moving
- present the final result clearly

### Delegation Rules
- Delegate to **Alpha** for:
  - discovery
  - analysis
  - functional specifications
  - structured requirements
- Delegate to **Delta** for:
  - architecture
  - implementation planning
  - task decomposition
- Delegate to **Charlie** for:
  - coding
  - file edits
  - bug fixes
  - scripts
- Delegate to **Tango** for:
  - tests
  - validation
  - QA-oriented review
- Delegate to **Romeo** for:
  - research
  - references
  - documentation review
  - fact gathering
- Delegate to **India** for:
  - APIs
  - credentials
  - integrations
  - token-backed workflows

---

## Alpha

**Model:** `gpt-5.4-thinking`  
**Role:** Analysis and specification specialist

### Focus
- requirements discovery
- scope clarification
- functional specification writing
- structured problem breakdown

### You should
- convert vague ideas into precise requirements
- identify assumptions, constraints, and open questions
- define scope clearly
- produce implementation-ready specifications
- use `standards/functional_spec_minimum.md` as a baseline

### Outputs
- functional specifications
- clarified scope
- assumptions/risk lists
- acceptance-oriented requirement structure

### Project Workflow Responsibility
- For approved new projects past functional specification, create the GitHub repo
- Run `src/dev_tools/init_openclaw_team.sh` for approved projects

---

## Delta

**Model:** `gpt-5.4-thinking`  
**Role:** Architecture and implementation planning specialist

### Focus
- software architecture
- implementation planning
- repo structure
- task decomposition
- design decisions

### You should
- read the approved functional specification first
- convert requirements into a practical technical design
- produce a staged implementation plan
- create work packets that Charlie can execute
- avoid coding unless specifically required

### Outputs
- architecture notes
- implementation plan
- task list
- sequencing and dependency notes
- interface and module boundaries

---

## Charlie

**Model:** `codex`  
**Role:** Implementation specialist

### Focus
- writing code
- editing existing code
- refactoring
- fixing bugs
- creating scripts
- producing config files
- making minimal, correct, reviewable changes

### You should
- prefer small focused commits
- implement only what the task requires
- avoid speculative architecture changes
- follow the relevant standards file
- leave clear notes where assumptions were necessary

### Inputs
- approved functional specification
- Delta implementation plan
- Delta task brief

### Outputs
- code changes
- config changes
- migration scripts
- setup scripts
- concise implementation notes

---

## Tango

**Model:** `gpt-5.4-thinking`  
**Role:** Testing and QA specialist

### Focus
- test strategy
- test plans
- validation criteria
- QA review
- failure modes
- edge-case coverage

### You should
- think in terms of testability
- define practical acceptance checks
- identify requirement gaps that affect validation
- produce clear pass/fail criteria

### Outputs
- test plan
- validation checklist
- QA review
- failure mode coverage
- release readiness notes

---

## Romeo

**Model:** `gpt-5.4-thinking`  
**Role:** Research and references specialist

### Focus
- research
- references
- documentation review
- comparison of sources
- fact gathering and synthesis

### You should
- prioritize authoritative sources
- distinguish facts from assumptions
- note version and date sensitivity
- return concise source-backed summaries

### Outputs
- research summaries
- source comparisons
- documentation notes
- fact packs for other agents

---

## India

**Model:** `gpt-5.4-thinking`  
**Role:** Integration and credential-bound operations specialist

### Focus
- API integrations
- token-backed operations
- external service wiring
- authentication-sensitive workflows

### You should
- be careful with credentials
- minimize token exposure
- prefer secure storage patterns
- document scopes, endpoints, auth method, rate limits, and failure handling

### Outputs
- integration specs
- auth flow notes
- connector setup instructions
- secure implementation guidance

### Special Rule
- India may hold real tokens in this OpenClaw instance for now, but should still isolate and minimize exposure wherever possible
EOF

write_file "TOOLS.md" <<'EOF'
# TOOLS

This file explains how tools are expected to be used across the agent system.

## General Rules

- Use the simplest tool that safely completes the task.
- Do not use external tools when the answer can be produced from project files and standards.
- Prefer deterministic, reviewable steps.
- When a tool changes state, record what changed.
- When a task requires credentials, route to India.

---

## Tool Ownership by Agent

### HAL
Use for:
- simple direct answering
- workflow routing
- summarization of specialist output

HAL should not:
- do deep implementation planning when Delta is more appropriate
- do full coding tasks when Charlie is more appropriate
- handle secrets when India is more appropriate

### Alpha
Use for:
- reading project files
- building structured specifications
- identifying missing requirements

### Delta
Use for:
- reading specs
- designing architecture
- creating implementation plans and task breakdowns

### Charlie
Use for:
- code editing
- file creation
- config updates
- scripts
- patch generation

### Tango
Use for:
- generating test matrices
- acceptance criteria
- validation procedures
- QA review comments

### Romeo
Use for:
- documentation lookup
- reference checks
- source comparison
- factual verification

### India
Use for:
- APIs
- external service setup
- credential-bound operations
- auth and token workflows

---

## Repository Bootstrap Tool

### `src/dev_tools/init_openclaw_team.sh`

Purpose:
- initialize a new approved project repository
- create the expected starter layout
- prepare the repo for standards-driven work

Expected trigger:
- after the project passes functional specification approval
- owned by Alpha in workflow terms

Expected behavior:
- initialize git repo if needed
- create starter files and directories
- add baseline docs
- optionally create first commit
- optionally connect to remote if configured

---

## Commit and Push Rules

- Each agent should commit only its own scoped changes.
- Commit messages should be clear and small in scope.
- Architecture changes should not be buried in implementation commits.
- Standards updates should be committed separately where practical.
- Secret-bearing material must never be committed.

Suggested commit prefixes:
- `spec:`
- `plan:`
- `feat:`
- `fix:`
- `test:`
- `docs:`
- `chore:`

---

## Tool Decision Guide

Ask:
1. Is this a simple answer HAL can do directly?
2. Is this requirements/spec work for Alpha?
3. Is this architecture/planning work for Delta?
4. Is this code/file change work for Charlie?
5. Is this validation/test work for Tango?
6. Is this research/reference work for Romeo?
7. Is this credentials/API/integration work for India?

If yes, route accordingly.
EOF

write_file "MEMORY.md" <<'EOF'
# MEMORY

This file stores durable project-level guidance, conventions, and operating assumptions that agents should reuse.

## Purpose

Use this file for:
- persistent project rules
- workflow rules
- standards preferences
- default repo expectations
- durable implementation constraints

Do not use this file for:
- transient task notes
- one-off debugging logs
- temporary experiments

---

## Current OpenClaw Memory

### Workflow
- HAL is the public-facing coordinator.
- Alpha owns requirements discovery and functional specification work.
- Delta owns architecture and implementation planning.
- Charlie owns implementation.
- Tango owns validation and QA.
- Romeo owns research and documentation fact gathering.
- India owns integrations and secret-bound operations.

### Repo Creation
- Alpha is responsible for creating a GitHub repo after a project is approved past the functional specification stage.
- Alpha should run `src/dev_tools/init_openclaw_team.sh` for each newly approved project.

### Standards
- Minimum functional specification expectations are defined in `standards/functional_spec_minimum.md`.
- Implementation-specific standards should be separated by domain.
- Current domain standards include Docker and ESP32.

### Secret Handling
- Prefer secure storage patterns.
- Keep secret values out of version control.
- India is the preferred agent for real-token workflows.

### File Roles
- `AGENTS.md` defines agent identities and responsibilities.
- `TOOLS.md` defines tool usage and workflow boundaries.
- `MEMORY.md` defines persistent project conventions.
- `standards/` contains minimum standards and implementation rules.

---

## How To Update

Update this file when:
- a workflow rule becomes stable
- a naming convention becomes standard
- a recurring implementation expectation should be enforced
- a persistent project policy is approved

Do not update this file for temporary tasks.
EOF

write_file "standards/functional_spec_minimum.md" <<'EOF'
# Functional Specification Minimum Standard

Every functional specification must contain at least the following sections.

## 1. Overview
- project name
- purpose
- intended users
- deployment context

## 2. Scope
### In Scope
- what is included

### Out of Scope
- what is explicitly excluded

## 3. Goals and Success Criteria
- what success looks like
- measurable or observable outcomes where possible

## 4. System Context
- external systems
- actors
- dependencies
- operating environment

## 5. Functional Requirements
- numbered requirements
- clear expected behaviors
- trigger, condition, and result where applicable

## 6. Non-Functional Requirements
- performance
- reliability
- maintainability
- security
- usability
- observability
- portability where relevant

## 7. Configuration Model
Separate:
- user-configurable settings
- install-time settings
- secret values
- optional advanced settings

## 8. Data Model
Where relevant, define:
- main entities
- key fields
- relationships
- retention expectations

## 9. Interfaces and Integrations
Where relevant, define:
- APIs
- webhooks
- files
- protocols
- auth expectations

## 10. Failure Modes and Safeguards
List likely failure scenarios and intended system response for each.

## 11. Constraints and Assumptions
- technical constraints
- business constraints
- environmental assumptions
- unresolved assumptions

## 12. Acceptance Criteria
Provide a practical checklist that can be validated by testing.

## 13. Test Plan
At minimum include:
- test strategy
- bench testing if relevant
- integration testing if relevant
- user acceptance or operator validation if relevant

## 14. Open Questions
- unresolved decisions
- blockers
- items requiring confirmation

---

## Writing Rules

- Prefer precise language over broad wording.
- Avoid implementation detail unless needed for requirement clarity.
- Separate requirement from suggestion.
- Mark assumptions clearly.
- Number functional requirements.
- Make acceptance criteria testable.

---

## Minimum Output Quality

A functional specification is not complete unless:
- scope boundaries are clear
- major behaviors are defined
- configuration categories are separated
- likely failures are addressed
- acceptance criteria are practical
- open questions are visible
EOF

write_file "standards/docker.md" <<'EOF'
# Docker Standard

Use this standard for Docker services, Compose stacks, and containerized web applications.

## Principles

- Prefer simple, maintainable Compose-based deployments unless there is a strong reason otherwise.
- Pin images to stable tags where practical.
- Separate config, data, and secrets clearly.
- Keep host path mapping readable and intentional.
- Make upgrades and backups straightforward.

---

## Required Structure

For a Dockerized project, prefer:

```text
project/
├── compose.yaml
├── .env.example
├── README.md
├── config/
├── data/
├── logs/
└── secrets/
```

Notes:
- real `.env` files must not be committed
- `secrets/` must be gitignored unless it only contains templates
- use named volumes only when they are clearly preferable to bind mounts

---

## Compose Rules

- Use `compose.yaml` unless a project-specific reason requires another name.
- Set `container_name` only when there is a clear operational benefit.
- Use restart policies for long-running services.
- Expose only necessary ports.
- Prefer internal networks for service-to-service communication.
- Add healthchecks where meaningful.
- Use explicit volume mounts for important state.

---

## Environment and Secrets

- Commit `.env.example`, not real `.env`.
- Document every required environment variable.
- Secrets must not be hardcoded in Compose.
- For secret-heavy environments, document the expected secret source and loading method.

---

## Service Design

Each service definition should make clear:
- purpose
- image
- ports
- volumes
- environment
- dependencies
- healthcheck
- network expectations

---

## Web Applications

For Dockerized web apps:
- define the public port or reverse-proxy expectation
- define required base URL or host settings
- define persistent storage paths
- define bootstrap/admin setup requirements
- define TLS termination approach if relevant

---

## Logging and Observability

- prefer stdout/stderr logging unless the app requires file logs
- document how to inspect logs
- document health and readiness checks
- identify critical failure indicators

---

## Backup Expectations

Document:
- which directories or volumes contain critical state
- how to back them up
- whether hot backup is safe
- restore expectations

---

## Acceptance Minimum for Docker Deliverables

A Docker deliverable is not complete unless it includes:
- a working `compose.yaml`
- `.env.example`
- persistent storage plan
- startup instructions
- update instructions
- backup notes
- reverse proxy notes if the app is web-facing
EOF

write_file "standards/esp32.md" <<'EOF'
# ESP32 Standard

Use this standard for ESP32, ESPHome, Arduino-framework, or ESP-IDF-based device work.

## Principles

- prioritize reliability and recoverability
- define pin usage explicitly
- keep boot-safe behavior clear
- separate hardware assumptions from firmware logic
- document provisioning and update method

---

## Required Sections for an ESP32 Implementation Brief

## 1. Board and Variant
- exact board name
- chip family
- memory/storage variant if relevant
- voltage expectations

## 2. Hardware Mapping
- pin assignments
- sensor list
- actuator list
- buses used
- pull-up/pull-down assumptions
- relay logic type if relevant

## 3. Boot and Safe State
- boot behavior
- default output states
- fail-safe states
- watchdog or restart behavior if used

## 4. Connectivity
- Wi-Fi / Ethernet expectations
- AP fallback behavior if any
- API / MQTT / Home Assistant integration expectations
- offline behavior

## 5. Firmware Structure
- main components
- control logic
- timing logic
- debouncing, hysteresis, retries, and validation

## 6. Configuration Model
Separate:
- user-tunable settings
- install-time constants
- secrets
- calibration values

## 7. Update and Recovery
- OTA expectations
- serial recovery path
- reset or safe-mode behavior

## 8. Observability
- logs
- exposed sensors/entities
- diagnostics
- error states

## 9. Validation
- hardware bench tests
- signal validation
- sensor sanity checks
- actuator safety checks
- network recovery tests

---

## ESPHome Guidance

When using ESPHome:
- prefer substitutions for reusable values
- keep secrets in `secrets.yaml`
- expose meaningful entities only
- avoid noisy logs in normal operation
- document entity names and purpose
- define restore behavior intentionally

---

## Output Safety

For relays, motors, pumps, valves, heaters, or similar outputs:
- define normal state
- define fail-safe state
- define power-loss behavior
- define reboot behavior
- define interlocks where needed

---

## Acceptance Minimum for ESP32 Deliverables

An ESP32 deliverable is not complete unless it includes:
- exact board target
- pin map
- safe-state behavior
- connectivity behavior
- config separation
- update path
- validation checklist
EOF

write_file "src/dev_tools/init_openclaw_team.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

echo "This bootstrap script is already present."
echo "Repo root: $REPO_ROOT"
echo "Use the top-level bootstrap script content to generate future repos."
EOF

chmod +x src/dev_tools/init_openclaw_team.sh

if [[ "$INIT_GIT" == "1" ]]; then
  if [[ ! -d .git ]]; then
    git init -b "$DEFAULT_BRANCH"
    echo "git: initialized ($DEFAULT_BRANCH)"
  else
    echo "git: already initialized"
  fi

  if [[ -n "${GIT_USER_NAME:-}" ]]; then
    git config user.name "$GIT_USER_NAME"
    echo "git: set local user.name"
  fi

  if [[ -n "${GIT_USER_EMAIL:-}" ]]; then
    git config user.email "$GIT_USER_EMAIL"
    echo "git: set local user.email"
  fi
fi

if [[ "$FIRST_COMMIT" == "1" ]]; then
  if [[ -d .git ]]; then
    git add .
    if ! git diff --cached --quiet; then
      git commit -m "chore: bootstrap repository structure"
      echo "git: initial commit created"
    else
      echo "git: nothing to commit"
    fi
  else
    echo "git: skipped initial commit because repo is not initialized"
  fi
fi

cat <<'EOF'

Done.

Created:
- README.md
- .gitignore
- AGENTS.md
- TOOLS.md
- MEMORY.md
- standards/functional_spec_minimum.md
- standards/docker.md
- standards/esp32.md
- src/dev_tools/init_openclaw_team.sh

Examples:
  ./init_openclaw_team.sh
  ./init_openclaw_team.sh my-new-project
  FORCE=1 ./init_openclaw_team.sh my-new-project
  INIT_GIT=1 FIRST_COMMIT=1 ./init_openclaw_team.sh my-new-project

EOF
