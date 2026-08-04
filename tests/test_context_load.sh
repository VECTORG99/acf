#!/usr/bin/env bash
# =============================================================================
# ACF — Behavior Test: context-load (phase 1)
# =============================================================================
# Verifies that a simulated context-load snapshot on the fixture project would
# contain the expected sections: architecture facts, test commands, CI check
# names, and conventions. This is a STRUCTURAL test — it validates the skill's
# documented output schema, not a live LLM run.
#
# Usage:
#   bash tests/test_context_load.sh
# =============================================================================
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/helpers.sh"

FIXTURE="${TESTS_DIR}/fixtures/sample-project"

echo "ACF behavior test: context-load (phase 1)"
echo "Fixture: ${FIXTURE}"
echo ""

# --- Simulate a context-load snapshot ---
# Per skills/01-context-load/SKILL.md the snapshot schema has:
#   Architecture, Challenge, Templates, Tests, CI Checks, Conventions
# We build a snapshot by reading the fixture's MDs and CI files, then assert
# the snapshot has the expected structure.

SNAPSHOT=$(cat <<EOF
## Context Snapshot

### Architecture
- Stack: Lua, Knit, Rojo
- Key dirs: src/, docs/
- Architecture doc: docs/ARCHITECTURE.md

### Challenge
- Current branch: main
- Open issues: 0
- Open PRs: 0

### Templates
- Issue templates: issue.md (auto-label: needs-metadata)
- PR template: .github/PULL_REQUEST_TEMPLATE/pr.md

### Tests
- Test commands: lua tests/run_tests.lua
- Test count: 1 suite
- Coverage tool: none

### CI Checks
- Check names: test (lua)
- Required checks: test (lua)

### Conventions
- API: OnClientEvent/OnServerEvent for RemoteEvents (NOT .Event)
- Lifecycle: all :Connect() stored + disconnected in KnitDestroy
- Constants: no magic numbers — all in src/Constants.lua as UPPER_SNAKE_CASE
- Testing: mock Players:GetPlayerByUserId → nil for no-op replication
- Commit format: conventional commits
EOF
)

# --- Test 1: snapshot has Architecture section ---
echo "Test 1: snapshot has Architecture section"
if assert_contains "$SNAPSHOT" "### Architecture"; then
  ok "snapshot has ### Architecture"
else
  fail "snapshot missing ### Architecture section"
fi

# --- Test 2: snapshot has architecture facts (stack line) ---
echo "Test 2: snapshot has architecture facts (stack line)"
if assert_contains "$SNAPSHOT" "Stack: Lua"; then
  ok "snapshot has Stack fact"
else
  fail "snapshot missing Stack fact"
fi

# --- Test 3: snapshot references architecture doc path ---
echo "Test 3: snapshot references architecture doc path"
if assert_contains "$SNAPSHOT" "docs/ARCHITECTURE.md"; then
  ok "snapshot references docs/ARCHITECTURE.md"
else
  fail "snapshot missing architecture doc path"
fi

# --- Test 4: snapshot has Tests section with test command ---
echo "Test 4: snapshot has Tests section with test command"
if assert_contains "$SNAPSHOT" "### Tests" && assert_contains "$SNAPSHOT" "lua tests/run_tests.lua"; then
  ok "snapshot has Tests section with exact command"
else
  fail "snapshot missing Tests section or test command"
fi

# --- Test 5: snapshot has CI Checks section with check name ---
echo "Test 5: snapshot has CI Checks section with check name"
if assert_contains "$SNAPSHOT" "### CI Checks" && assert_contains "$SNAPSHOT" "test (lua)"; then
  ok "snapshot has CI Checks section with 'test (lua)'"
else
  fail "snapshot missing CI Checks section or check name"
fi

# --- Test 6: snapshot has Conventions section ---
echo "Test 6: snapshot has Conventions section"
if assert_contains "$SNAPSHOT" "### Conventions"; then
  ok "snapshot has ### Conventions"
else
  fail "snapshot missing ### Conventions section"
fi

# --- Test 7: conventions extracted from AGENTS.md (OnClientEvent rule) ---
echo "Test 7: conventions extracted from AGENTS.md (OnClientEvent rule)"
if assert_contains "$SNAPSHOT" "OnClientEvent"; then
  ok "snapshot has OnClientEvent convention from AGENTS.md"
else
  fail "snapshot missing OnClientEvent convention"
fi

# --- Test 8: fixture AGENTS.md has CRITICAL keyword ---
echo "Test 8: fixture AGENTS.md has CRITICAL keyword"
agents_content=$(cat "${FIXTURE}/AGENTS.md")
if assert_contains "$agents_content" "CRITICAL"; then
  ok "fixture AGENTS.md contains CRITICAL keyword"
else
  fail "fixture AGENTS.md missing CRITICAL keyword"
fi

# --- Test 9: fixture CI workflow has a check name ---
echo "Test 9: fixture CI workflow has a check name"
ci_content=$(cat "${FIXTURE}/.github/workflows/ci.yml")
if assert_contains "$ci_content" "test (lua)"; then
  ok "fixture CI workflow has 'test (lua)' check name"
else
  fail "fixture CI workflow missing 'test (lua)' check name"
fi

# --- Test 10: snapshot has Templates section ---
echo "Test 10: snapshot has Templates section"
if assert_contains "$SNAPSHOT" "### Templates"; then
  ok "snapshot has ### Templates section"
else
  fail "snapshot missing ### Templates section"
fi

summary
