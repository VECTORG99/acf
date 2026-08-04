#!/usr/bin/env bash
# =============================================================================
# ACF — Behavior Test Harness Runner
# =============================================================================
# Runs all behavior test scripts and reports a combined summary.
# Exits 0 if all tests pass, 1 if any fail.
#
# Usage:
#   bash tests/run-all.sh
# =============================================================================
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

TESTS=(
  "context-load (phase 1)"    "${SCRIPT_DIR}/test_context_load.sh"
  "stack-audit (phase 2)"     "${SCRIPT_DIR}/test_stack_audit.sh"
  "issue-craft (phase 3)"     "${SCRIPT_DIR}/test_issue_craft.sh"
  "pr-context (phase 4)"      "${SCRIPT_DIR}/test_pr_context.sh"
  "compaction (phase 7)"      "${SCRIPT_DIR}/test_compaction.sh"
  "caveman (phase 8)"         "${SCRIPT_DIR}/test_caveman.sh"
  "label-metadata"            "${SCRIPT_DIR}/test_label_metadata.sh"
  "orchestrator"              "${SCRIPT_DIR}/test_orchestrator.sh"
)

TOTAL_PASS=0
TOTAL_FAIL=0
SUITE_RESULTS=()

echo "═══════════════════════════════════════════════════════════════"
echo " ACF — Behavior Test Harness"
echo "═══════════════════════════════════════════════════════════════"
echo ""

i=0
while [[ $i -lt ${#TESTS[@]} ]]; do
  name="${TESTS[$i]}"
  script="${TESTS[$((i + 1))]}"
  i=$((i + 2))

  echo "── ${name} ──────────────────────────────────────────────────"
  output=$(bash "$script" 2>&1)
  exit_code=$?
  echo "$output"
  echo ""

  if [[ $exit_code -eq 0 ]]; then
    SUITE_RESULTS+=("PASS  ${name}")
    pass_count=$(echo "$output" | grep -oE '[0-9]+ passed' | head -1 | grep -oE '^[0-9]+' || echo 0)
    TOTAL_PASS=$((TOTAL_PASS + pass_count))
  else
    SUITE_RESULTS+=("FAIL  ${name}")
    fail_count=$(echo "$output" | grep -oE '[0-9]+ failed' | head -1 | grep -oE '^[0-9]+' || echo 0)
    TOTAL_FAIL=$((TOTAL_FAIL + fail_count))
  fi
done

echo "═══════════════════════════════════════════════════════════════"
echo " SUITE RESULTS"
echo "═══════════════════════════════════════════════════════════════"
for r in "${SUITE_RESULTS[@]}"; do
  printf "  %s\n" "$r"
done
echo ""
echo "Total: ${TOTAL_PASS} tests passed, ${TOTAL_FAIL} tests failed"
echo "═══════════════════════════════════════════════════════════════"

if [[ $TOTAL_FAIL -gt 0 ]]; then
  exit 1
fi
exit 0
