#!/usr/bin/env bash
# =============================================================================
# ACF — Behavior Test: orchestrator (acf skill)
# =============================================================================
# Verifies that the orchestrator SKILL.md (skills/acf/SKILL.md) delegates to
# all 9 phases (0-8) and contains the delegation table.
# This is a STRUCTURAL test — it validates the skill file's content.
#
# Usage:
#   bash tests/test_orchestrator.sh
# =============================================================================
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/helpers.sh"

echo "ACF behavior test: orchestrator (acf skill)"
echo ""

SKILL_FILE="${SKILLS}/acf/SKILL.md"

if ! assert_file_exists "$SKILL_FILE"; then
  fail "orchestrator SKILL.md not found" "$SKILL_FILE"
  exit 1
fi

CONTENT=$(cat "$SKILL_FILE")

# --- Test 1: orchestrator mentions phase 0 (graph-scope) ---
echo "Test 1: orchestrator mentions phase 0 (graph-scope)"
if assert_contains "$CONTENT" "graph-scope"; then
  ok "orchestrator mentions graph-scope (phase 0)"
else
  fail "orchestrator missing graph-scope (phase 0)"
fi

# --- Test 2: orchestrator mentions phase 1 (context-load) ---
echo "Test 2: orchestrator mentions phase 1 (context-load)"
if assert_contains "$CONTENT" "context-load"; then
  ok "orchestrator mentions context-load (phase 1)"
else
  fail "orchestrator missing context-load (phase 1)"
fi

# --- Test 3: orchestrator mentions phase 2 (stack-audit) ---
echo "Test 3: orchestrator mentions phase 2 (stack-audit)"
if assert_contains "$CONTENT" "stack-audit"; then
  ok "orchestrator mentions stack-audit (phase 2)"
else
  fail "orchestrator missing stack-audit (phase 2)"
fi

# --- Test 4: orchestrator mentions phase 3 (issue-craft) ---
echo "Test 4: orchestrator mentions phase 3 (issue-craft)"
if assert_contains "$CONTENT" "issue-craft"; then
  ok "orchestrator mentions issue-craft (phase 3)"
else
  fail "orchestrator missing issue-craft (phase 3)"
fi

# --- Test 5: orchestrator mentions phase 4 (pr-context) ---
echo "Test 5: orchestrator mentions phase 4 (pr-context)"
if assert_contains "$CONTENT" "pr-context"; then
  ok "orchestrator mentions pr-context (phase 4)"
else
  fail "orchestrator missing pr-context (phase 4)"
fi

# --- Test 6: orchestrator mentions phase 5 (frontend-preview) ---
echo "Test 6: orchestrator mentions phase 5 (frontend-preview)"
if assert_contains "$CONTENT" "frontend-preview"; then
  ok "orchestrator mentions frontend-preview (phase 5)"
else
  fail "orchestrator missing frontend-preview (phase 5)"
fi

# --- Test 7: orchestrator mentions phase 7 (compaction) ---
echo "Test 7: orchestrator mentions phase 7 (compaction)"
if assert_contains "$CONTENT" "compaction"; then
  ok "orchestrator mentions compaction (phase 7)"
else
  fail "orchestrator missing compaction (phase 7)"
fi

# --- Test 8: orchestrator mentions phase 8 (caveman) ---
echo "Test 8: orchestrator mentions phase 8 (caveman)"
if assert_contains "$CONTENT" "caveman"; then
  ok "orchestrator mentions caveman (phase 8)"
else
  fail "orchestrator missing caveman (phase 8)"
fi

# --- Test 9: orchestrator mentions label-metadata (cross-cutting) ---
echo "Test 9: orchestrator mentions label-metadata (cross-cutting)"
if assert_contains "$CONTENT" "label-metadata"; then
  ok "orchestrator mentions label-metadata (cross-cutting)"
else
  fail "orchestrator missing label-metadata"
fi

# --- Test 10: orchestrator has a delegation table ---
echo "Test 10: orchestrator has a delegation table"
if assert_contains "$CONTENT" "Delegation"; then
  ok "orchestrator has a Delegation section"
else
  fail "orchestrator missing Delegation section"
fi

# --- Test 11: delegation table references all 9 phase skills ---
echo "Test 11: delegation table references all 9 phase skills"
all_refs=1
for skill in "09-graph-scope" "01-context-load" "02-stack-audit" "03-issue-craft" "04-pr-context" "05-frontend-preview" "07-compaction" "08-caveman"; do
  if ! assert_contains "$CONTENT" "$skill"; then
    fail "delegation table missing reference to $skill"
    all_refs=0
    break
  fi
done
if [[ $all_refs -eq 1 ]]; then
  ok "delegation table references all 8 phase skills (+ label-metadata)"
fi

# --- Test 12: orchestrator has Pipeline Phases section ---
echo "Test 12: orchestrator has Pipeline Phases section"
if assert_contains "$CONTENT" "Pipeline Phases"; then
  ok "orchestrator has Pipeline Phases section"
else
  fail "orchestrator missing Pipeline Phases section"
fi

# --- Test 13: orchestrator documents all 9 phase numbers (0-8) ---
echo "Test 13: orchestrator documents all 9 phase numbers (0-8)"
all_phases=1
for n in 0 1 2 3 4 5 6 7 8; do
  if ! echo "$CONTENT" | grep -qE "^${n}\. |Phase ${n}|phase ${n}"; then
    # Also check for the phase number in the pipeline list
    if ! echo "$CONTENT" | grep -qE "${n}\. [A-Z]"; then
      fail "orchestrator missing phase ${n}"
      all_phases=0
      break
    fi
  fi
done
if [[ $all_phases -eq 1 ]]; then
  ok "orchestrator documents all 9 phases (0-8)"
fi

# --- Test 14: orchestrator mentions progress file ---
echo "Test 14: orchestrator mentions progress file"
if assert_contains "$CONTENT" "progress file"; then
  ok "orchestrator mentions progress file"
else
  fail "orchestrator missing progress file reference"
fi

summary
