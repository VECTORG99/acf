#!/usr/bin/env bash
# =============================================================================
# ACF — Behavior Test: compaction (phase 7)
# =============================================================================
# Verifies that a compacted snapshot uses the XML-tagged output structure
# defined in skills/07-compaction/SKILL.md:
#   <current_focus>, <stack>, <tests>, <ci>, <architecture>, <conventions>,
#   <completed_phases>
# This is a STRUCTURAL test — it validates the skill's documented output schema.
#
# Usage:
#   bash tests/test_compaction.sh
# =============================================================================
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/helpers.sh"

echo "ACF behavior test: compaction (phase 7)"
echo ""

# --- Simulate a compacted snapshot ---
# Per skills/07-compaction/SKILL.md the XML-tagged output structure has:
#   <current_focus>, <stack>, <tests>, <ci>, <architecture>, <conventions>,
#   <completed_phases>
COMPACTED=$(cat <<'EOF'
<current_focus>
Crafting issue #18: fix flashlight :FireServer() bug
</current_focus>

<stack>
- Open PRs: 3 | Orphan: 1 | Stale issues: 2
- Close gaps: PR#38→Issue#29
- Escaped issues: #51
- Library opportunities: roact-hooks for #17
</stack>

<tests>
- lua tests/run_tests.lua (12 tests)
- Coverage: none
</tests>

<ci>
- test (lua) (from ci.yml)
</ci>

<architecture>
- Stack: Lua, Knit, Rojo
- Key dirs: src/, docs/
- Architecture doc: docs/ARCHITECTURE.md
</architecture>

<conventions>
- Labels: type + priority + area required
- Commit: conventional commits
- Branch: feature/|fix/|docs/
</conventions>

<completed_phases>
- context-load: done — snapshot built
- stack-audit: done — 4 findings
- issue-craft: in progress — draft at /tmp/issue-body.md
</completed_phases>
EOF
)

# --- Test 1: compacted snapshot has <current_focus> tag ---
echo "Test 1: compacted snapshot has <current_focus> tag"
if assert_contains "$COMPACTED" "<current_focus>"; then
  ok "compacted snapshot has <current_focus>"
else
  fail "compacted snapshot missing <current_focus> tag"
fi

# --- Test 2: compacted snapshot has <stack> tag ---
echo "Test 2: compacted snapshot has <stack> tag"
if assert_contains "$COMPACTED" "<stack>"; then
  ok "compacted snapshot has <stack>"
else
  fail "compacted snapshot missing <stack> tag"
fi

# --- Test 3: compacted snapshot has <tests> tag ---
echo "Test 3: compacted snapshot has <tests> tag"
if assert_contains "$COMPACTED" "<tests>"; then
  ok "compacted snapshot has <tests>"
else
  fail "compacted snapshot missing <tests> tag"
fi

# --- Test 4: compacted snapshot has <ci> tag ---
echo "Test 4: compacted snapshot has <ci> tag"
if assert_contains "$COMPACTED" "<ci>"; then
  ok "compacted snapshot has <ci>"
else
  fail "compacted snapshot missing <ci> tag"
fi

# --- Test 5: compacted snapshot has <architecture> tag ---
echo "Test 5: compacted snapshot has <architecture> tag"
if assert_contains "$COMPACTED" "<architecture>"; then
  ok "compacted snapshot has <architecture>"
else
  fail "compacted snapshot missing <architecture> tag"
fi

# --- Test 6: compacted snapshot has <conventions> tag ---
echo "Test 6: compacted snapshot has <conventions> tag"
if assert_contains "$COMPACTED" "<conventions>"; then
  ok "compacted snapshot has <conventions>"
else
  fail "compacted snapshot missing <conventions> tag"
fi

# --- Test 7: compacted snapshot has <completed_phases> tag ---
echo "Test 7: compacted snapshot has <completed_phases> tag"
if assert_contains "$COMPACTED" "<completed_phases>"; then
  ok "compacted snapshot has <completed_phases>"
else
  fail "compacted snapshot missing <completed_phases> tag"
fi

# --- Test 8: <tests> tag contains exact test command ---
echo "Test 8: <tests> tag contains exact test command"
if echo "$COMPACTED" | sed -n '/<tests>/,/<\/tests>/p' | grep -q 'lua tests/run_tests.lua'; then
  ok "<tests> tag contains exact test command"
else
  fail "<tests> tag missing exact test command"
fi

# --- Test 9: <ci> tag contains check name ---
echo "Test 9: <ci> tag contains check name"
if echo "$COMPACTED" | sed -n '/<ci>/,/<\/ci>/p' | grep -q 'test (lua)'; then
  ok "<ci> tag contains 'test (lua)' check name"
else
  fail "<ci> tag missing check name"
fi

# --- Test 10: <stack> tag has orphan/stale counts ---
echo "Test 10: <stack> tag has orphan/stale counts"
if echo "$COMPACTED" | sed -n '/<stack>/,/<\/stack>/p' | grep -qE 'Orphan: [0-9]+' && \
   echo "$COMPACTED" | sed -n '/<stack>/,/<\/stack>/p' | grep -qE 'Stale issues: [0-9]+'; then
  ok "<stack> tag has orphan and stale counts"
else
  fail "<stack> tag missing orphan/stale counts"
fi

# --- Test 11: SKILL.md documents XML-tagged output ---
echo "Test 11: compaction SKILL.md documents XML-tagged output"
skill_content=$(cat "${SKILLS}/07-compaction/SKILL.md")
if assert_contains "$skill_content" "<current_focus>" && assert_contains "$skill_content" "<stack>"; then
  ok "SKILL.md documents XML-tagged output structure"
else
  fail "SKILL.md missing XML-tagged output documentation"
fi

# --- Test 12: SKILL.md documents token estimation heuristic ---
echo "Test 12: compaction SKILL.md documents chars//4 heuristic"
if assert_contains "$skill_content" "chars // 4"; then
  ok "SKILL.md documents chars//4 token heuristic"
else
  fail "SKILL.md missing chars//4 token heuristic"
fi

summary
