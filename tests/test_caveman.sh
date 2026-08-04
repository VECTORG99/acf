#!/usr/bin/env bash
# =============================================================================
# ACF — Behavior Test: caveman (phase 8)
# =============================================================================
# Verifies that a simulated caveman snapshot is under 500 tokens (using the
# chars//4 heuristic) and follows the caveman format from
# skills/08-caveman/SKILL.md.
# This is a STRUCTURAL test — it validates the skill's documented output schema.
#
# Usage:
#   bash tests/test_caveman.sh
# =============================================================================
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/helpers.sh"

echo "ACF behavior test: caveman (phase 8)"
echo ""

# --- Simulate a caveman snapshot ---
# Per skills/08-caveman/SKILL.md the caveman format is bare paths, counts,
# labels, and commands with zero prose.
CAVEMAN=$(cat <<'EOF'
ACF@sample | branch:main | issues:0 | PRs:0

STACK
orphan:0 | stale:0 | gaps:none | esc:none | lib:0

TESTS
lua tests/run_tests.lua → 12pass
cov:none

CI
test (lua)@ci.yml

ARCH
stack:Lua,Knit,Rojo
dirs:src/ docs/
arch:docs/ARCHITECTURE.md

LABELS
type:bug|enhancement|docs|refactor|chore|test|security
pri:P0|P1|P2|P3
area:backend|frontend|ci|docs|security|devops

CONV
commit:conventional
branch:feature/|fix/|docs/

NOW
fix flashlight :FireServer()
NEXT
gh issue create --title "fix: flashlight :FireServer()"
EOF
)

# --- Test 1: caveman snapshot is under 500 tokens (chars//4) ---
echo "Test 1: caveman snapshot is under 500 tokens (chars//4)"
char_count=${#CAVEMAN}
token_est=$((char_count / 4))
if [[ $token_est -lt 500 ]]; then
  ok "caveman snapshot is ${token_est} tokens (${char_count} chars) — under 500"
else
  fail "caveman snapshot is ${token_est} tokens (${char_count} chars) — over 500"
fi

# --- Test 2: caveman snapshot has STACK section ---
echo "Test 2: caveman snapshot has STACK section"
if assert_contains "$CAVEMAN" "STACK"; then
  ok "caveman snapshot has STACK section"
else
  fail "caveman snapshot missing STACK section"
fi

# --- Test 3: caveman snapshot has TESTS section ---
echo "Test 3: caveman snapshot has TESTS section"
if assert_contains "$CAVEMAN" "TESTS"; then
  ok "caveman snapshot has TESTS section"
else
  fail "caveman snapshot missing TESTS section"
fi

# --- Test 4: caveman snapshot has CI section ---
echo "Test 4: caveman snapshot has CI section"
if assert_contains "$CAVEMAN" "CI"; then
  ok "caveman snapshot has CI section"
else
  fail "caveman snapshot missing CI section"
fi

# --- Test 5: caveman snapshot has NOW section ---
echo "Test 5: caveman snapshot has NOW section"
if assert_contains "$CAVEMAN" "NOW"; then
  ok "caveman snapshot has NOW section"
else
  fail "caveman snapshot missing NOW section"
fi

# --- Test 6: caveman snapshot has NEXT section ---
echo "Test 6: caveman snapshot has NEXT section"
if assert_contains "$CAVEMAN" "NEXT"; then
  ok "caveman snapshot has NEXT section"
else
  fail "caveman snapshot missing NEXT section"
fi

# --- Test 7: caveman TESTS has exact test command ---
echo "Test 7: caveman TESTS has exact test command"
if assert_contains "$CAVEMAN" "lua tests/run_tests.lua"; then
  ok "caveman TESTS has exact test command"
else
  fail "caveman TESTS missing exact test command"
fi

# --- Test 8: caveman uses symbols (→) not prose ---
echo "Test 8: caveman uses symbols (→) not prose"
if assert_contains "$CAVEMAN" "→"; then
  ok "caveman uses → symbol"
else
  fail "caveman missing → symbol"
fi

# --- Test 9: caveman CI uses @ format (check@workflow) ---
echo "Test 9: caveman CI uses @ format (check@workflow)"
if echo "$CAVEMAN" | grep -qE 'test \(lua\)@ci\.yml'; then
  ok "caveman CI uses check@workflow format"
else
  fail "caveman CI missing check@workflow format"
fi

# --- Test 10: SKILL.md documents <500 token target ---
echo "Test 10: caveman SKILL.md documents <500 token target"
skill_content=$(cat "${SKILLS}/08-caveman/SKILL.md")
if assert_contains "$skill_content" "<500"; then
  ok "SKILL.md documents <500 token target"
else
  fail "SKILL.md missing <500 token target"
fi

# --- Test 11: SKILL.md documents bare caveman last resort ---
echo "Test 11: caveman SKILL.md documents bare caveman last resort"
if assert_contains "$skill_content" "Bare Caveman"; then
  ok "SKILL.md documents bare caveman last resort"
else
  fail "SKILL.md missing bare caveman documentation"
fi

# --- Test 12: SKILL.md documents chars//4 or token estimation ---
echo "Test 12: caveman SKILL.md references token budget table"
if assert_contains "$skill_content" "Token Budget"; then
  ok "SKILL.md has Token Budget table"
else
  fail "SKILL.md missing Token Budget table"
fi

summary
