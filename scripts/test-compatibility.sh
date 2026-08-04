#!/usr/bin/env bash
# =============================================================================
# ACF — Multi-Agent Compatibility Tester
# =============================================================================
# Installs ACF into a target project for a given agent (or all agents) and
# verifies that every SKILL.md is present, parseable, and spec-compliant.
#
# This script automates the "skill discovery" portion of the compatibility
# matrix. The "triggers correctly" portion requires a live agent session and
# is marked NEEDS HUMAN VERIFICATION in docs/COMPATIBILITY.md.
#
# Usage:
#   bash scripts/test-compatibility.sh                       # test ALL agents (temp dir)
#   bash scripts/test-compatibility.sh <agent> <project>     # test one agent in a project
#   bash scripts/test-compatibility.sh --self-test           # internal consistency check
#
# Agents: devin, claude, cursor, codex, agents, opencode
# =============================================================================
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
INSTALL="${REPO_ROOT}/install.sh"

# Read the canonical version from VERSION (if present).
CANONICAL_VERSION=""
if [[ -f "${REPO_ROOT}/VERSION" ]]; then
  CANONICAL_VERSION="$(tr -d '[:space:]' < "${REPO_ROOT}/VERSION")"
fi

# All supported agents in deterministic order.
AGENT_ORDER=(devin claude cursor codex agents opencode)

# Agent → relative skill directory path.
declare -A AGENT_PATHS=(
  ["devin"]=".devin/skills"
  ["claude"]=".claude/skills"
  ["cursor"]=".cursor/skills"
  ["codex"]=".codex/skills"
  ["agents"]=".agents/skills"
  ["opencode"]=".opencode/skills"
)

# The 10 skills that must be installed: 1 orchestrator + 9 sub-skills.
SKILL_DIRS=(acf 01-context-load 02-stack-audit 03-issue-craft 04-pr-context 05-frontend-preview 06-label-metadata 07-compaction 08-caveman 09-graph-scope)

# Reference files that must accompany the orchestrator (progressive disclosure).
REF_FILES=(phase-details.md installation.md compaction-tiers.md)

# Counters.
PASS=0
FAIL=0
FAILED_CHECKS=()

# Temp directories created during a run — cleaned up on exit.
TEMP_DIRS=()

# -----------------------------------------------------------------------------
# Helpers
# -----------------------------------------------------------------------------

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
  FAILED_CHECKS+=("$1")
}

# Create a temp dir and register it for cleanup. Echoes the path.
mktmp() {
  local d
  d="$(mktemp -d "/tmp/acf-compat-XXXXXX")"
  TEMP_DIRS+=("$d")
  echo "$d"
}

# Clean up all temp directories created during the run.
cleanup() {
  for d in "${TEMP_DIRS[@]:-}"; do
    [[ -n "$d" ]] && rm -rf "$d"
  done
}
trap cleanup EXIT

# Extract the YAML frontmatter block from a SKILL.md (without delimiters).
# Prints the frontmatter text to stdout, or empty if none found.
extract_frontmatter() {
  local file="$1"
  awk '
    /^---[ \t]*$/ {
      if (!in_fm) { in_fm = 1; next }
      else        { exit }
    }
    in_fm { print }
  ' "$file"
}

# Extract the value of a top-level YAML key from a frontmatter block.
# Handles simple scalars and YAML block scalars (>- , |-, >, |).
extract_field() {
  local fm="$1"
  local key="$2"
  printf '%s\n' "$fm" | awk -v k="$key" '
    $0 ~ "^" k ":" {
      val = $0
      sub("^" k ":[ \\t]*", "", val)
      sub("^[|>][-+]?[ \\t]*", "", val)
      if (val != "") printf "%s ", val
      in_block = 1
      next
    }
    in_block {
      if ($0 ~ "^[ \t]+") {
        line = $0
        sub("^[ \t]+", "", line)
        printf "%s ", line
      } else {
        in_block = 0
      }
    }
  ' | sed 's/[[:space:]]*$//'
}

# Extract metadata.version from a frontmatter block.
extract_version() {
  local fm="$1"
  printf '%s\n' "$fm" | awk -F'"' '
    /^[[:space:]]*version:[[:space:]]*"/ {print $2; exit}
    /^[[:space:]]*version:[[:space:]]*/ {
      v=$0; sub(/^[[:space:]]*version:[[:space:]]*/,"",v); print v; exit
    }
  '
}

# -----------------------------------------------------------------------------
# Core: verify a single agent's installation in a target directory.
#   $1 = target project root (absolute)
#   $2 = agent name
# Returns 0 if all checks pass, 1 if any fail.
# -----------------------------------------------------------------------------
verify_agent() {
  local target="$1"
  local agent="$2"
  local rel="${AGENT_PATHS[$agent]:-}"
  local skills_dir="${target}/${rel}"
  local agent_fail=0

  echo ""
  echo "━━ Agent: ${agent} (${rel}/)"
  echo ""

  # --- Check 1: skill directory exists ---
  if [[ ! -d "$skills_dir" ]]; then
    fail "skill directory missing: ${rel}/"
    return 1
  fi
  ok "skill directory exists: ${rel}/"

  # --- Check 2: all 10 SKILL.md files present ---
  local missing_skills=0
  for skill in "${SKILL_DIRS[@]}"; do
    local skill_file="${skills_dir}/${skill}/SKILL.md"
    if [[ ! -f "$skill_file" ]]; then
      fail "SKILL.md missing: ${rel}/${skill}/SKILL.md"
      missing_skills=1
    fi
  done
  if [[ $missing_skills -eq 0 ]]; then
    ok "all 10 SKILL.md files present (1 orchestrator + 9 sub-skills)"
  else
    agent_fail=1
  fi

  # --- Check 3: frontmatter parseable (name, description, metadata.version) ---
  local fm_errors=0
  for skill in "${SKILL_DIRS[@]}"; do
    local skill_file="${skills_dir}/${skill}/SKILL.md"
    [[ -f "$skill_file" ]] || continue

    local fm
    fm="$(extract_frontmatter "$skill_file")"

    if [[ -z "$fm" ]]; then
      fail "frontmatter unparseable: ${rel}/${skill}/SKILL.md"
      fm_errors=1
      continue
    fi

    local name desc ver
    name="$(extract_field "$fm" "name")"
    desc="$(extract_field "$fm" "description")"
    ver="$(extract_version "$fm")"

    if [[ -z "$name" ]]; then
      fail "missing 'name' field: ${rel}/${skill}/SKILL.md"
      fm_errors=1
    fi
    if [[ -z "$desc" ]]; then
      fail "missing 'description' field: ${rel}/${skill}/SKILL.md"
      fm_errors=1
    fi
    if [[ -z "$ver" ]]; then
      fail "missing 'metadata.version' field: ${rel}/${skill}/SKILL.md"
      fm_errors=1
    fi
  done
  if [[ $fm_errors -eq 0 ]]; then
    ok "all frontmatter parseable (name, description, metadata.version present)"
  else
    agent_fail=1
  fi

  # --- Check 4: references/ directory installed for orchestrator ---
  local refs_dir="${skills_dir}/acf/references"
  if [[ ! -d "$refs_dir" ]]; then
    fail "references/ directory missing: ${rel}/acf/references/"
    agent_fail=1
  else
    local ref_missing=0
    for ref in "${REF_FILES[@]}"; do
      if [[ ! -f "${refs_dir}/${ref}" ]]; then
        fail "reference file missing: ${rel}/acf/references/${ref}"
        ref_missing=1
      fi
    done
    if [[ $ref_missing -eq 0 ]]; then
      ok "references/ directory installed with ${#REF_FILES[@]} files"
    else
      agent_fail=1
    fi
  fi

  # --- Check 5: metadata.version matches VERSION file (if present) ---
  if [[ -n "$CANONICAL_VERSION" ]]; then
    local ver_mismatch=0
    for skill in "${SKILL_DIRS[@]}"; do
      local skill_file="${skills_dir}/${skill}/SKILL.md"
      [[ -f "$skill_file" ]] || continue
      local fm ver
      fm="$(extract_frontmatter "$skill_file")"
      ver="$(extract_version "$fm")"
      if [[ -n "$ver" ]] && [[ "$ver" != "$CANONICAL_VERSION" ]]; then
        fail "version mismatch: ${rel}/${skill}/SKILL.md has '${ver}', expected '${CANONICAL_VERSION}'"
        ver_mismatch=1
      fi
    done
    if [[ $ver_mismatch -eq 0 ]]; then
      ok "all metadata.version fields match VERSION (${CANONICAL_VERSION})"
    else
      agent_fail=1
    fi
  fi

  # --- Per-agent summary ---
  if [[ $agent_fail -eq 0 ]]; then
    echo ""
    echo "  → ${agent}: ALL CHECKS PASSED"
  else
    echo ""
    echo "  → ${agent}: CHECKS FAILED"
  fi

  return $agent_fail
}

# -----------------------------------------------------------------------------
# Mode: test a single agent in a given project path.
#   $1 = agent name, $2 = project path
# -----------------------------------------------------------------------------
run_single() {
  local agent="$1"
  local project="$2"

  # Validate agent name.
  local valid=0
  for a in "${AGENT_ORDER[@]}"; do
    [[ "$a" == "$agent" ]] && valid=1
  done
  if [[ $valid -eq 0 ]]; then
    echo "ERROR: Unknown agent '${agent}'. Valid: ${AGENT_ORDER[*]}" >&2
    exit 1
  fi

  echo "ACF compatibility tester — single agent"
  echo "Agent:   ${agent}"
  echo "Project: ${project}"
  echo "Repo:    ${REPO_ROOT}"
  echo ""

  # Install ACF into the project for this agent.
  echo "Installing ACF via install.sh --agent ${agent} ${project} ..."
  if ! bash "$INSTALL" "$project" --agent "$agent" >/dev/null 2>&1; then
    fail "install.sh --agent ${agent} ${project} exited non-zero"
    print_summary
    exit 1
  fi
  ok "install.sh succeeded for agent '${agent}'"

  # Verify the installation.
  verify_agent "$project" "$agent"
  local result=$?

  print_summary
  if [[ $result -ne 0 ]] || [[ $FAIL -gt 0 ]]; then
    exit 1
  fi
  exit 0
}

# -----------------------------------------------------------------------------
# Mode: test ALL agents in sequence (install to a temp dir, verify each).
# -----------------------------------------------------------------------------
run_all() {
  echo "ACF compatibility tester — all agents"
  echo "Repo: ${REPO_ROOT}"
  echo ""

  local tmp
  tmp="$(mktmp)"
  echo "Temp project: ${tmp}"
  echo ""

  # Install to all agents at once.
  echo "Installing ACF via install.sh --all ${tmp} ..."
  if ! bash "$INSTALL" "$tmp" --all >/dev/null 2>&1; then
    fail "install.sh --all ${tmp} exited non-zero"
    print_summary
    exit 1
  fi
  ok "install.sh --all succeeded for all 6 agents"

  local total_fail=0
  for agent in "${AGENT_ORDER[@]}"; do
    if ! verify_agent "$tmp" "$agent"; then
      total_fail=1
    fi
  done

  print_summary
  if [[ $total_fail -ne 0 ]] || [[ $FAIL -gt 0 ]]; then
    exit 1
  fi
  exit 0
}

# -----------------------------------------------------------------------------
# Mode: self-test — internal consistency check (no install needed).
# Verifies that the script's own data (agent list, skill list, paths) matches
# the repo's actual structure.
# -----------------------------------------------------------------------------
run_self_test() {
  echo "ACF compatibility tester — self-test"
  echo "Repo: ${REPO_ROOT}"
  echo ""

  # --- Self-test 1: every agent path maps to a known agent ---
  echo "Self-test 1: agent path map covers all agents in AGENT_ORDER"
  local map_ok=1
  for a in "${AGENT_ORDER[@]}"; do
    if [[ -z "${AGENT_PATHS[$a]:-}" ]]; then
      fail "agent '${a}' has no path in AGENT_PATHS"
      map_ok=0
    fi
  done
  if [[ $map_ok -eq 1 ]]; then
    ok "all ${#AGENT_ORDER[@]} agents have paths in AGENT_PATHS"
  fi

  # --- Self-test 2: SKILL_DIRS matches the actual skills/ source ---
  echo "Self-test 2: SKILL_DIRS matches skills/ source directory"
  local src_ok=1
  for skill in "${SKILL_DIRS[@]}"; do
    if [[ ! -d "${REPO_ROOT}/skills/${skill}" ]]; then
      fail "SKILL_DIRS references missing source: skills/${skill}/"
      src_ok=0
    fi
    if [[ ! -f "${REPO_ROOT}/skills/${skill}/SKILL.md" ]]; then
      fail "source SKILL.md missing: skills/${skill}/SKILL.md"
      src_ok=0
    fi
  done
  # Also check we didn't miss any skill directories in skills/.
  for d in "${REPO_ROOT}"/skills/*/; do
    [[ -d "$d" ]] || continue
    local base
    base="$(basename "$d")"
    local found=0
    for skill in "${SKILL_DIRS[@]}"; do
      [[ "$skill" == "$base" ]] && found=1
    done
    if [[ $found -eq 0 ]]; then
      fail "skills/${base}/ exists in repo but not in SKILL_DIRS"
      src_ok=0
    fi
  done
  if [[ $src_ok -eq 1 ]]; then
    ok "SKILL_DIRS matches skills/ source (${#SKILL_DIRS[@]} skills)"
  fi

  # --- Self-test 3: references/ files exist in source orchestrator ---
  echo "Self-test 3: REF_FILES match source orchestrator references/"
  local ref_ok=1
  local src_refs="${REPO_ROOT}/.devin/skills/acf/references"
  if [[ ! -d "$src_refs" ]]; then
    fail "source references/ directory missing: .devin/skills/acf/references/"
    ref_ok=0
  else
    for ref in "${REF_FILES[@]}"; do
      if [[ ! -f "${src_refs}/${ref}" ]]; then
        fail "source reference file missing: .devin/skills/acf/references/${ref}"
        ref_ok=0
      fi
    done
    # Check for extra reference files not in REF_FILES.
    for f in "$src_refs"/*; do
      [[ -f "$f" ]] || continue
      local base
      base="$(basename "$f")"
      local found=0
      for ref in "${REF_FILES[@]}"; do
        [[ "$ref" == "$base" ]] && found=1
      done
      if [[ $found -eq 0 ]]; then
        fail "references/${base} exists in source but not in REF_FILES"
        ref_ok=0
      fi
    done
  fi
  if [[ $ref_ok -eq 1 ]]; then
    ok "REF_FILES match source references/ (${#REF_FILES[@]} files)"
  fi

  # --- Self-test 4: install.sh exists and is executable ---
  echo "Self-test 4: install.sh exists"
  if [[ -f "$INSTALL" ]]; then
    ok "install.sh found at ${INSTALL#${REPO_ROOT}/}"
  else
    fail "install.sh not found at ${INSTALL}"
  fi

  # --- Self-test 5: VERSION file readable and non-empty ---
  echo "Self-test 5: VERSION file readable"
  if [[ -n "$CANONICAL_VERSION" ]]; then
    ok "VERSION file read: '${CANONICAL_VERSION}'"
  else
    fail "VERSION file missing or empty"
  fi

  # --- Self-test 6: frontmatter extraction works on a real SKILL.md ---
  echo "Self-test 6: frontmatter extraction works"
  local test_file="${REPO_ROOT}/skills/acf/SKILL.md"
  local fm name desc ver
  fm="$(extract_frontmatter "$test_file")"
  name="$(extract_field "$fm" "name")"
  desc="$(extract_field "$fm" "description")"
  ver="$(extract_version "$fm")"
  if [[ -n "$name" ]] && [[ -n "$desc" ]] && [[ -n "$ver" ]]; then
    ok "frontmatter parsed: name='${name}', version='${ver}', desc=${#desc} chars"
  else
    fail "frontmatter extraction failed on skills/acf/SKILL.md"
  fi

  # --- Self-test 7: do a real install+verify on a temp dir for one agent ---
  echo "Self-test 7: end-to-end install+verify (devin, temp dir)"
  local tmp
  tmp="$(mktmp)"
  if bash "$INSTALL" "$tmp" --agent devin >/dev/null 2>&1; then
    ok "install.sh --agent devin succeeded in temp dir"
    # Quick verify: check 10 skills present.
    local n
    n="$(find "${tmp}/.devin/skills" -name "SKILL.md" -type f | wc -l)"
    if [[ "$n" -eq 10 ]]; then
      ok "temp install has 10 SKILL.md files"
    else
      fail "temp install has ${n} SKILL.md files (expected 10)"
    fi
    # Quick verify: references/ present.
    if [[ -d "${tmp}/.devin/skills/acf/references" ]]; then
      ok "temp install has references/ directory"
    else
      fail "temp install missing references/ directory"
    fi
  else
    fail "install.sh --agent devin failed in temp dir"
  fi

  print_summary
  if [[ $FAIL -gt 0 ]]; then
    exit 1
  fi
  exit 0
}

# -----------------------------------------------------------------------------
# Summary printer
# -----------------------------------------------------------------------------
print_summary() {
  echo ""
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo " Compatibility Test Summary"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
  echo "  ${PASS} passed, ${FAIL} failed (of $((PASS + FAIL)) checks)"
  if [[ $FAIL -gt 0 ]]; then
    echo ""
    echo "  Failed checks:"
    for c in "${FAILED_CHECKS[@]}"; do
      echo "    - $c"
    done
  fi
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
}

# -----------------------------------------------------------------------------
# Usage
# -----------------------------------------------------------------------------
usage() {
  cat >&2 <<EOF
Usage: bash scripts/test-compatibility.sh [options]

Options:
  (no args)                 Test ALL 6 agents (install to a temp dir, verify each)
  <agent> <project>         Install + verify one agent in the given project path
  --self-test               Run internal consistency checks (no install needed)
  -h, --help                Print this help message

Agents: ${AGENT_ORDER[*]}

Examples:
  bash scripts/test-compatibility.sh
  bash scripts/test-compatibility.sh devin /tmp/my-project
  bash scripts/test-compatibility.sh --self-test
EOF
}

# -----------------------------------------------------------------------------
# Argument parsing
# -----------------------------------------------------------------------------

if [[ $# -eq 0 ]]; then
  run_all
  exit $?
fi

case "$1" in
  --self-test)
    run_self_test
    exit $?
    ;;
  -h|--help)
    usage
    exit 0
    ;;
  *)
    # Single-agent mode: need agent + project path.
    if [[ $# -lt 2 ]]; then
      usage
      echo "ERROR: single-agent mode requires <agent> <project>" >&2
      exit 1
    fi
    run_single "$1" "$2"
    exit $?
    ;;
esac
