#!/usr/bin/env bash
# =============================================================================
# ACF — Behavior Test: issue-craft (phase 3)
# =============================================================================
# Verifies that a crafted issue has the expected structure:
# - Title in "<type>: <description>" format
# - Labels: type + priority + area (minimum 3)
# - Acceptance criteria as checkboxes
# - Test commands referenced
# - Complexity field
# This is a STRUCTURAL test — it validates the skill's documented output schema.
#
# Usage:
#   bash tests/test_issue_craft.sh
# =============================================================================
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/helpers.sh"

echo "ACF behavior test: issue-craft (phase 3)"
echo ""

# --- Simulate a crafted issue ---
# Per skills/03-issue-craft/SKILL.md the issue structure has:
#   Title (<type>: <desc>), Labels (type+priority+area), Body with
#   Summary, Context, Affected Files, AC checkboxes, Validation, Complexity
ISSUE_TITLE="fix: flashlight uses :Fire() instead of :FireServer()"
ISSUE_LABELS=("bug" "priority:P1" "area:backend" "ready-to-implement")
ISSUE_BODY=$(cat <<EOF
## Summary
The flashlight tool calls :Fire() on the client instead of :FireServer(),
causing the server to never receive the activation event.

## Context
- Architecture: docs/ARCHITECTURE.md
- Related: #17

## Affected Files (best guess)
- src/client/Controllers/FlashlightController.lua
- tests/test_flashlight.lua

## Acceptance Criteria
- [ ] FlashlightController calls :FireServer() instead of :Fire()
- [ ] Regression test added in tests/test_flashlight.lua
- [ ] 12 tests pass — lua tests/run_tests.lua
- [ ] CI check "test (lua)" passes
- [ ] Convention: OnClientEvent for RemoteEvents (from AGENTS.md)

## Validation
lua tests/run_tests.lua

## Complexity
Simple
- 1 file, <50 lines, obvious fix
EOF
)

# --- Test 1: title has "<type>: <description>" format ---
echo "Test 1: title has '<type>: <description>' format"
if echo "$ISSUE_TITLE" | grep -qE '^(feat|fix|docs|refactor|chore|test|security): .+'; then
  ok "title matches '<type>: <description>' format"
else
  fail "title does not match '<type>: <description>' format" "got: $ISSUE_TITLE"
fi

# --- Test 2: labels include a type label ---
echo "Test 2: labels include a type label"
has_type=0
for label in "${ISSUE_LABELS[@]}"; do
  case "$label" in
    bug|enhancement|documentation|refactor|chore|test|security)
      has_type=1; break ;;
  esac
done
if [[ $has_type -eq 1 ]]; then
  ok "labels include a type label"
else
  fail "labels missing a type label"
fi

# --- Test 3: labels include a priority label ---
echo "Test 3: labels include a priority label"
has_pri=0
for label in "${ISSUE_LABELS[@]}"; do
  case "$label" in
    priority:P0|priority:P1|priority:P2|priority:P3)
      has_pri=1; break ;;
  esac
done
if [[ $has_pri -eq 1 ]]; then
  ok "labels include a priority label"
else
  fail "labels missing a priority label"
fi

# --- Test 4: labels include an area label ---
echo "Test 4: labels include an area label"
has_area=0
for label in "${ISSUE_LABELS[@]}"; do
  case "$label" in
    area:backend|area:frontend|area:ci|area:docs|area:security|area:devops)
      has_area=1; break ;;
  esac
done
if [[ $has_area -eq 1 ]]; then
  ok "labels include an area label"
else
  fail "labels missing an area label"
fi

# --- Test 5: at least 3 labels (type + priority + area) ---
echo "Test 5: at least 3 labels (type + priority + area)"
if [[ ${#ISSUE_LABELS[@]} -ge 3 ]]; then
  ok "issue has ${#ISSUE_LABELS[@]} labels (>= 3)"
else
  fail "issue has only ${#ISSUE_LABELS[@]} labels (need >= 3)"
fi

# --- Test 6: body has Acceptance Criteria with checkboxes ---
echo "Test 6: body has Acceptance Criteria with checkboxes"
if assert_contains "$ISSUE_BODY" "## Acceptance Criteria" && echo "$ISSUE_BODY" | grep -qE '^- \[ \]'; then
  ok "body has AC section with checkbox items"
else
  fail "body missing AC section or checkboxes"
fi

# --- Test 7: AC references a test command ---
echo "Test 7: AC references a test command"
if echo "$ISSUE_BODY" | grep -qE 'tests pass.*lua tests/run_tests.lua'; then
  ok "AC references exact test command"
else
  fail "AC missing test command reference"
fi

# --- Test 8: AC references a CI check name ---
echo "Test 8: AC references a CI check name"
if echo "$ISSUE_BODY" | grep -qE 'CI check.*test \(lua\)'; then
  ok "AC references CI check name"
else
  fail "AC missing CI check name reference"
fi

# --- Test 9: body has Validation section with command ---
echo "Test 9: body has Validation section with command"
if assert_contains "$ISSUE_BODY" "## Validation" && assert_contains "$ISSUE_BODY" "lua tests/run_tests.lua"; then
  ok "body has Validation section with command"
else
  fail "body missing Validation section or command"
fi

# --- Test 10: body has Complexity field ---
echo "Test 10: body has Complexity field"
if assert_contains "$ISSUE_BODY" "## Complexity"; then
  ok "body has ## Complexity section"
else
  fail "body missing ## Complexity section"
fi

# --- Test 11: body has Summary section ---
echo "Test 11: body has Summary section"
if assert_contains "$ISSUE_BODY" "## Summary"; then
  ok "body has ## Summary section"
else
  fail "body missing ## Summary section"
fi

# --- Test 12: body has Context section referencing architecture ---
echo "Test 12: body has Context section referencing architecture"
if assert_contains "$ISSUE_BODY" "## Context" && assert_contains "$ISSUE_BODY" "docs/ARCHITECTURE.md"; then
  ok "body has Context section with architecture doc path"
else
  fail "body missing Context section or architecture path"
fi

# --- Test 13: SKILL.md documents max 2 AC for autonomous issues ---
echo "Test 13: issue-craft SKILL.md documents max 2 AC rule"
skill_content=$(cat "${SKILLS}/03-issue-craft/SKILL.md")
if assert_contains "$skill_content" "Max 2 AC"; then
  ok "SKILL.md documents 'Max 2 AC' rule"
else
  fail "SKILL.md missing 'Max 2 AC' rule"
fi

summary
