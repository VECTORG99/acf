# Changelog

All notable changes to ACF (Agent Context Forge) are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Head+tail preservation in compaction (phase 7) — adapted from Kimi Code PR #1313
- Framework-specific conventions extraction in context-load (phase 1)
- Multi-agent compatibility tester (`scripts/test-compatibility.sh`) —
  installs ACF into a temp project for each of the 6 supported agents and
  verifies all 10 SKILL.md files are present, parseable, and version-aligned
  (31 automated checks; "triggers correctly" remains manual)
- Compatibility test matrix in `docs/COMPATIBILITY.md` tracking the
  skill-discovery (automated) and trigger-behavior (manual) dimensions
- Automated behavior test harness (`tests/run-all.sh` + 8 suite scripts) —
  95 structural tests validating each sub-skill's documented output schema
  against the canonical templates and label taxonomy
- Sample fixture project under `tests/fixtures/sample-project/` for the
  behavior harness
- Behavior harness wired into the `test-suite` CI workflow

### Changed
- Test suite grew from 38 → 164 tests (69 script + 95 behavior)
- ROADMAP maturity and distance-to-v1.0 updated for the new test coverage

## [0.3.0] - 2026-08-04

### Added
- Graph-scope skill (phase 0): dependency graph decomposition for large projects
  — narrows context-load scope to the affected subgraph (60-90% context reduction)
- Orchestrator progressive disclosure: lean SKILL.md body (138 lines) + references/
  directory with phase-details.md, installation.md, compaction-tiers.md
- skills/acf/ as portable source of truth for the orchestrator (was only in
  .devin/skills/acf/)
- CI mirror sync now verifies acf/ orchestrator in addition to sub-skills
- 38 tests across 4 suites (validate, install, integration, benchmark)

### Changed
- Orchestrator description reduced from 795 → 190 chars (Claude.ai 200-char limit)
- Installer excludes acf/ from sub-skills loop (orchestrator is copied separately)
- All docs updated for 9-phase pipeline (0-8), 10 SKILL.md files per agent

## [0.2.0] - 2026-08-04

### Added
- Multi-agent compatibility layer (6 agents: Devin, Claude Code, Cursor, Codex,
  OpenCode, OpenClaw) with universal installer (install.sh)
- Context compaction (phase 7, inspired by Kimi CLI) and caveman mode (phase 8,
  extreme compression <500 tokens)
- Security baseline: SECURITY.md, CODEOWNERS, CI secret scan, skill validation CI
- Comprehensive documentation: 7 docs (ARCHITECTURE, FLOW, IDEAS, PROCESS,
  COMPACTION, COMPATIBILITY, ROADMAP)
- Test suite: 35 tests across 4 suites (validate, install, integration, benchmark)
- Label taxonomy with structured labels (type + priority + area + status)
- Issue and PR templates (contextualized)

### Changed
- Renamed from ContextForge to ACF (Agent Context Forge)
- 8-phase pipeline (1-8) with orchestrator + 8 sub-skills

## [0.1.0] - 2026-07-31

### Added
- Initial ContextForge skill architecture
- Orchestrator skill with deepwork + oracle pattern
- 6 sub-skills: context-load, stack-audit, issue-craft, pr-context,
  frontend-preview, label-metadata
