#!/usr/bin/env bash
# =============================================================================
# ACF — Behavior Test: label-metadata (cross-cutting)
# =============================================================================
# Verifies that the label taxonomy in skills/06-label-metadata/SKILL.md covers
# all canonical label categories: type, priority, area, status, enhancement.
# This is a STRUCTURAL test — it validates the skill file's content.
#
# Usage:
#   bash tests/test_label_metadata.sh
# =============================================================================
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/helpers.sh"

echo "ACF behavior test: label-metadata (cross-cutting)"
echo ""

SKILL_FILE="${SKILLS}/06-label-metadata/SKILL.md"

if ! assert_file_exists "$SKILL_FILE"; then
  fail "label-metadata SKILL.md not found" "$SKILL_FILE"
  exit 1
fi

CONTENT=$(cat "$SKILL_FILE")

# --- Test 1: SKILL.md has Type Labels section ---
echo "Test 1: SKILL.md has Type Labels section"
if assert_contains "$CONTENT" "Type Labels"; then
  ok "SKILL.md has Type Labels section"
else
  fail "SKILL.md missing Type Labels section"
fi

# --- Test 2: all type labels are defined ---
echo "Test 2: all type labels are defined"
all_types=1
for label in bug enhancement documentation refactor chore test security; do
  if ! assert_contains "$CONTENT" "$label"; then
    fail "type label missing: $label"
    all_types=0
    break
  fi
done
if [[ $all_types -eq 1 ]]; then
  ok "all 7 type labels are defined"
fi

# --- Test 3: SKILL.md has Priority Labels section ---
echo "Test 3: SKILL.md has Priority Labels section"
if assert_contains "$CONTENT" "Priority Labels"; then
  ok "SKILL.md has Priority Labels section"
else
  fail "SKILL.md missing Priority Labels section"
fi

# --- Test 4: all priority labels are defined ---
echo "Test 4: all priority labels are defined"
all_pri=1
for label in "priority:P0" "priority:P1" "priority:P2" "priority:P3"; do
  if ! assert_contains "$CONTENT" "$label"; then
    fail "priority label missing: $label"
    all_pri=0
    break
  fi
done
if [[ $all_pri -eq 1 ]]; then
  ok "all 4 priority labels are defined"
fi

# --- Test 5: SKILL.md has Area Labels section ---
echo "Test 5: SKILL.md has Area Labels section"
if assert_contains "$CONTENT" "Area Labels"; then
  ok "SKILL.md has Area Labels section"
else
  fail "SKILL.md missing Area Labels section"
fi

# --- Test 6: all area labels are defined ---
echo "Test 6: all area labels are defined"
all_area=1
for label in "area:backend" "area:frontend" "area:ci" "area:docs" "area:security" "area:devops"; do
  if ! assert_contains "$CONTENT" "$label"; then
    fail "area label missing: $label"
    all_area=0
    break
  fi
done
if [[ $all_area -eq 1 ]]; then
  ok "all 6 area labels are defined"
fi

# --- Test 7: SKILL.md has Status Labels section ---
echo "Test 7: SKILL.md has Status Labels section"
if assert_contains "$CONTENT" "Status Labels"; then
  ok "SKILL.md has Status Labels section"
else
  fail "SKILL.md missing Status Labels section"
fi

# --- Test 8: all status labels are defined ---
echo "Test 8: all status labels are defined"
all_status=1
for label in "ready-to-implement" "needs-metadata" "blocked" "needs-human"; do
  if ! assert_contains "$CONTENT" "$label"; then
    fail "status label missing: $label"
    all_status=0
    break
  fi
done
if [[ $all_status -eq 1 ]]; then
  ok "all 4 status labels are defined"
fi

# --- Test 9: SKILL.md has Enhancement Labels section ---
echo "Test 9: SKILL.md has Enhancement Labels section"
if assert_contains "$CONTENT" "Enhancement Labels"; then
  ok "SKILL.md has Enhancement Labels section"
else
  fail "SKILL.md missing Enhancement Labels section"
fi

# --- Test 10: enhancement labels are defined ---
echo "Test 10: enhancement labels are defined"
all_enh=1
for label in "library-review" "batch-delivery"; do
  if ! assert_contains "$CONTENT" "$label"; then
    fail "enhancement label missing: $label"
    all_enh=0
    break
  fi
done
if [[ $all_enh -eq 1 ]]; then
  ok "both enhancement labels are defined"
fi

# --- Test 11: SKILL.md documents required labels per issue ---
echo "Test 11: SKILL.md documents required labels per issue"
if assert_contains "$CONTENT" "Required Labels per Issue"; then
  ok "SKILL.md documents required labels per issue"
else
  fail "SKILL.md missing 'Required Labels per Issue' section"
fi

# --- Test 12: SKILL.md documents gh label create commands ---
echo "Test 12: SKILL.md documents gh label create commands"
if assert_contains "$CONTENT" "gh label create"; then
  ok "SKILL.md documents 'gh label create' setup commands"
else
  fail "SKILL.md missing 'gh label create' setup commands"
fi

summary
