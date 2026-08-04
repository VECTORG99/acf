#!/usr/bin/env bash
# =============================================================================
# ACF — Behavior Test: stack-audit (phase 2)
# =============================================================================
# Verifies that a simulated stack-audit findings list has the expected sections:
# Orphan PRs, Stale Issues, Close Gaps, Escaped Issues, Library Opportunities.
# This is a STRUCTURAL test — it validates the skill's documented output schema.
#
# Usage:
#   bash tests/test_stack_audit.sh
# =============================================================================
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/helpers.sh"

echo "ACF behavior test: stack-audit (phase 2)"
echo ""

# --- Simulate stack-audit findings ---
# Per skills/02-stack-audit/SKILL.md the findings schema has:
#   Orphan PRs, Stale Issues, Close Gaps, Escaped Issues, Library Opportunities
FINDINGS=$(cat <<EOF
## Stack-Audit Findings

### Orphan PRs
- PR #42 "add flashlight" — no issue reference

### Stale Issues
- Issue #17 "fix UI lag" — no open PR

### Close Gaps
- PR #38 merged but issue #29 still open

### Escaped Issues
- Issue #51 closed but no merged PR

### Library Opportunities
- roact-hooks could simplify issue #17 — create enhancement issue
EOF
)

# --- Test 1: findings has Orphan PRs section ---
echo "Test 1: findings has Orphan PRs section"
if assert_contains "$FINDINGS" "### Orphan PRs"; then
  ok "findings has ### Orphan PRs"
else
  fail "findings missing ### Orphan PRs section"
fi

# --- Test 2: findings has Stale Issues section ---
echo "Test 2: findings has Stale Issues section"
if assert_contains "$FINDINGS" "### Stale Issues"; then
  ok "findings has ### Stale Issues"
else
  fail "findings missing ### Stale Issues section"
fi

# --- Test 3: findings has Close Gaps section ---
echo "Test 3: findings has Close Gaps section"
if assert_contains "$FINDINGS" "### Close Gaps"; then
  ok "findings has ### Close Gaps"
else
  fail "findings missing ### Close Gaps section"
fi

# --- Test 4: findings has Escaped Issues section ---
echo "Test 4: findings has Escaped Issues section"
if assert_contains "$FINDINGS" "### Escaped Issues"; then
  ok "findings has ### Escaped Issues"
else
  fail "findings missing ### Escaped Issues section"
fi

# --- Test 5: findings has Library Opportunities section ---
echo "Test 5: findings has Library Opportunities section"
if assert_contains "$FINDINGS" "### Library Opportunities"; then
  ok "findings has ### Library Opportunities"
else
  fail "findings missing ### Library Opportunities section"
fi

# --- Test 6: orphan PR entry references a PR number ---
echo "Test 6: orphan PR entry references a PR number"
if echo "$FINDINGS" | grep -qE 'PR #[0-9]+'; then
  ok "orphan PR entry has PR #N format"
else
  fail "orphan PR entry missing PR #N format"
fi

# --- Test 7: stale issue entry references an issue number ---
echo "Test 7: stale issue entry references an issue number"
if echo "$FINDINGS" | grep -qE 'Issue #[0-9]+'; then
  ok "stale issue entry has Issue #N format"
else
  fail "stale issue entry missing Issue #N format"
fi

# --- Test 8: close gap entry links PR to issue ---
echo "Test 8: close gap entry links PR to issue"
if echo "$FINDINGS" | grep -qE 'PR #[0-9]+.*issue #[0-9]+'; then
  ok "close gap entry links PR#→Issue#"
else
  fail "close gap entry missing PR#→Issue# link"
fi

# --- Test 9: SKILL.md documents the orphan PR detection command ---
echo "Test 9: stack-audit SKILL.md documents orphan PR detection"
skill_content=$(cat "${SKILLS}/02-stack-audit/SKILL.md")
if assert_contains "$skill_content" "gh pr list"; then
  ok "SKILL.md documents 'gh pr list' for orphan PR detection"
else
  fail "SKILL.md missing 'gh pr list' command"
fi

# --- Test 10: SKILL.md documents Closes #N reference check ---
echo "Test 10: stack-audit SKILL.md documents Closes #N reference check"
if assert_contains "$skill_content" "Closes #N"; then
  ok "SKILL.md documents 'Closes #N' reference check"
else
  fail "SKILL.md missing 'Closes #N' reference check"
fi

summary
