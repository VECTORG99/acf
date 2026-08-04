#!/usr/bin/env bash
# =============================================================================
# ACF — Behavior Test: pr-context (phase 4)
# =============================================================================
# Verifies that a crafted PR body has the expected structure:
# - Closes #N reference
# - Scope Lock checkboxes
# - Acceptance Criteria checkboxes
# - Test commands in Verification
# - CI check names
# This is a STRUCTURAL test — it validates the skill's documented output schema.
#
# Usage:
#   bash tests/test_pr_context.sh
# =============================================================================
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/helpers.sh"

echo "ACF behavior test: pr-context (phase 4)"
echo ""

# --- Simulate a crafted PR body ---
# Per skills/04-pr-context/SKILL.md the PR body structure has:
#   Summary, Closes #N, Scope Lock, Changes, Verification, CI Checks Expected,
#   Acceptance Criteria
PR_BODY=$(cat <<EOF
## Summary
Fixed the flashlight tool to use :FireServer() instead of :Fire() so the
server receives the activation event.

## Closes
Closes #17

## Scope Lock
- [x] This PR stays within the issue scope
- [ ] Out-of-scope changes: none

## Changes
- src/client/Controllers/FlashlightController.lua — :Fire() → :FireServer()
- tests/test_flashlight.lua — added regression test

## Verification
- [x] lua tests/run_tests.lua — 12 tests pass
- [x] luau-analyze — no new errors

## CI Checks Expected
- [ ] test (lua) (from workflow: ci.yml)

## Acceptance Criteria
- [x] FlashlightController calls :FireServer() instead of :Fire()
- [x] Regression test added in tests/test_flashlight.lua
- [x] 12 tests pass — lua tests/run_tests.lua
- [x] CI check "test (lua)" passes
EOF
)

# --- Test 1: PR body has Closes #N ---
echo "Test 1: PR body has Closes #N"
if echo "$PR_BODY" | grep -qE 'Closes #[0-9]+'; then
  ok "PR body has 'Closes #N' reference"
else
  fail "PR body missing 'Closes #N' reference"
fi

# --- Test 2: PR body has Scope Lock section ---
echo "Test 2: PR body has Scope Lock section"
if assert_contains "$PR_BODY" "## Scope Lock"; then
  ok "PR body has ## Scope Lock section"
else
  fail "PR body missing ## Scope Lock section"
fi

# --- Test 3: Scope Lock has checkboxes ---
echo "Test 3: Scope Lock has checkboxes"
if echo "$PR_BODY" | grep -A2 "## Scope Lock" | grep -qE '\- \[[ x]\]'; then
  ok "Scope Lock has checkbox items"
else
  fail "Scope Lock missing checkbox items"
fi

# --- Test 4: PR body has Verification section ---
echo "Test 4: PR body has Verification section"
if assert_contains "$PR_BODY" "## Verification"; then
  ok "PR body has ## Verification section"
else
  fail "PR body missing ## Verification section"
fi

# --- Test 5: Verification references exact test command ---
echo "Test 5: Verification references exact test command"
if echo "$PR_BODY" | grep -A5 "## Verification" | grep -q 'lua tests/run_tests.lua'; then
  ok "Verification references exact test command"
else
  fail "Verification missing exact test command"
fi

# --- Test 6: PR body has CI Checks Expected section ---
echo "Test 6: PR body has CI Checks Expected section"
if assert_contains "$PR_BODY" "## CI Checks Expected"; then
  ok "PR body has ## CI Checks Expected section"
else
  fail "PR body missing ## CI Checks Expected section"
fi

# --- Test 7: CI check references real check name ---
echo "Test 7: CI check references real check name"
if echo "$PR_BODY" | grep -A3 "## CI Checks Expected" | grep -q 'test (lua)'; then
  ok "CI Checks section references 'test (lua)'"
else
  fail "CI Checks section missing 'test (lua)' check name"
fi

# --- Test 8: PR body has Acceptance Criteria section ---
echo "Test 8: PR body has Acceptance Criteria section"
if assert_contains "$PR_BODY" "## Acceptance Criteria"; then
  ok "PR body has ## Acceptance Criteria section"
else
  fail "PR body missing ## Acceptance Criteria section"
fi

# --- Test 9: AC has checkboxes ---
echo "Test 9: AC has checkboxes"
if echo "$PR_BODY" | grep -A10 "## Acceptance Criteria" | grep -qE '\- \[[ x]\]'; then
  ok "Acceptance Criteria has checkbox items"
else
  fail "Acceptance Criteria missing checkbox items"
fi

# --- Test 10: PR body has Summary section ---
echo "Test 10: PR body has Summary section"
if assert_contains "$PR_BODY" "## Summary"; then
  ok "PR body has ## Summary section"
else
  fail "PR body missing ## Summary section"
fi

# --- Test 11: SKILL.md documents Closes #N as mandatory ---
echo "Test 11: pr-context SKILL.md documents Closes #N as mandatory"
skill_content=$(cat "${SKILLS}/04-pr-context/SKILL.md")
if assert_contains "$skill_content" "Closes #N"; then
  ok "SKILL.md documents 'Closes #N'"
else
  fail "SKILL.md missing 'Closes #N' documentation"
fi

# --- Test 12: SKILL.md documents scope lock rule ---
echo "Test 12: pr-context SKILL.md documents scope lock rule"
if assert_contains "$skill_content" "Scope Lock" || assert_contains "$skill_content" "scope lock"; then
  ok "SKILL.md documents scope lock"
else
  fail "SKILL.md missing scope lock documentation"
fi

summary
