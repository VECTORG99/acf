#!/usr/bin/env bash
# =============================================================================
# ACF — Behavior Test Helpers
# =============================================================================
# Shared helpers for the behavior test harness. Sourced by each test script.
# Provides PASS/FAIL counters, assertion helpers, and path resolution.
# =============================================================================
set -uo pipefail

# Resolve paths relative to the tests/ directory
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
REPO_ROOT="$(cd "${TESTS_DIR}/.." && pwd)"
FIXTURE="${TESTS_DIR}/fixtures/sample-project"
SKILLS="${REPO_ROOT}/skills"

PASS=0
FAIL=0
FAILED_TESTS=()

ok() {
  printf "  PASS  %s\n" "$1"
  PASS=$((PASS + 1))
}

fail() {
  printf "  FAIL  %s\n" "$1"
  if [[ -n "${2:-}" ]]; then
    printf "        %s\n" "$2"
  fi
  FAIL=$((FAIL + 1))
  FAILED_TESTS+=("$1")
}

# Assert a file exists
assert_file_exists() {
  local f="$1"
  if [[ -f "$f" ]]; then
    return 0
  else
    return 1
  fi
}

# Assert a directory exists
assert_dir_exists() {
  local d="$1"
  if [[ -d "$d" ]]; then
    return 0
  else
    return 1
  fi
}

# Assert a string contains a substring
assert_contains() {
  local haystack="$1" needle="$2"
  if echo "$haystack" | grep -qF -- "$needle"; then
    return 0
  else
    return 1
  fi
}

# Assert a string matches a regex
assert_matches() {
  local haystack="$1" pattern="$2"
  if echo "$haystack" | grep -qE -- "$pattern" 2>/dev/null; then
    return 0
  else
    return 1
  fi
}

# Print the test summary and exit with the right code
summary() {
  echo ""
  echo "Summary: ${PASS} passed, ${FAIL} failed (of $((PASS + FAIL)) tests)"
  if [[ $FAIL -gt 0 ]]; then
    echo ""
    echo "Failed tests:"
    for t in "${FAILED_TESTS[@]}"; do
      echo "  - $t"
    done
    exit 1
  fi
  exit 0
}
