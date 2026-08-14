# Changelog

All notable changes to ACF (Agent Context Forge) are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.0.0] - 2026-08-05

### Summary

**ACF v1.0.0 — Production Ready.** This release marks the transition from
alpha to stable. All 9 skills have been audited and improved, the security
audit is complete, the MCP server exposes ACF to non-SKILL.md agents, ACF
has been adopted in real projects (Artemisa, Herne), and the frontend-preview
phase is validated with real Playwright integration.

### Added — v1.0 Features
- **MCP server** (`mcp-server/`) — exposes 7 ACF tools via stdio JSON-RPC 2.0
  for agents that don't support SKILL.md (Copilot, Aider, Continue, Zed).
  Zero Python dependencies, 36 tests. Closes #12
- **Security audit** (`docs/SECURITY-AUDIT.md`) — formal threat model, 8
  findings with mitigations, hardening guide for users, security checklist
  for contributors. Closes #13
- **Playwright integration test** (`tests/frontend-preview/`) — 13 tests
  validating dev server detection, screenshot capture, visual diff, stash
  safety, and graceful degradation. Closes #14
- **Adoption report** (`docs/ADOPTION-REPORT.md`) — ACF adopted in Artemisa
  (#772) and Herne (#149) with sample issues crafted using ACF methodology.
  Closes #1, #5, #8
- **Error Handling sections** in all 10 SKILL.md files (orchestrator + 9
  sub-skills) — covers gh CLI not installed, auth failures, rate limits,
  missing files, command failures
- **Empty State Handling** in context-load, stack-audit, and graph-scope
  — covers missing ARCHITECTURE.md, no workflows, no issues/PRs, <5 files
- **Concrete examples** in 7 skills — filled-in snapshots, findings, issues,
  PR bodies, compaction before/after, caveman output, graph.json
- **Circular dependency handling** in graph-scope — DFS detection, warning-only
  reporting, visited-set skip in blast-radius traversal
- **Cache invalidation** in graph-scope — content hash (mtimes + file count),
  hash comparison on next run, rebuild triggers documented
- **Stash conflict handling** in frontend-preview — explicit safety criteria,
  conflict surfacing format, 7-step recovery procedure
- **Dev server detection** in frontend-preview — package.json script detection,
  common port scanning (3000, 5173, 8080, 4000, 4200, 8000, 8888),
  framework-specific command table (Next.js, Vite, CRA, Vue, SvelteKit, Nuxt, Astro)
- **Playwright fallback** in frontend-preview — Puppeteer alternative, manual
  screenshot instructions, graceful degradation to Lightweight Mode
- **Label validation** in issue-craft — `gh label list` check before creation,
  validation of 1 type + 1 priority + 1 area minimum
- **Base branch detection** in pr-context — `git symbolic-ref` primary,
  `gh repo view --json defaultBranchRef` fallback
- **Type/label mapping** in issue-craft — explicit table: feat→enhancement,
  fix→bug, docs→documentation, etc.
- **Pagination** in stack-audit — `--limit 100`, multi-call strategy,
  `gh search` alternative for targeted queries
- **Prompt injection section** in SECURITY.md — attack examples, defenses,
  user responsibilities
- **Supply chain section** in SECURITY.md — fork risks, mitigations,
  pre-install verification steps

### Changed
- **Language consistency** — removed all Spanish phrases from English docs
  (armar un issue → craft an issue, lanzar un PR → open a PR, Binario → Binary)
- **Test suite grew** from 164 → 213 tests (69 script + 95 behavior + 36 MCP
  + 13 Playwright)
- **ROADMAP updated** — Phase 1 (Alpha Stabilization) complete, Phase 2 (Beta)
  partially complete (adoption done, metrics pending), Phase 5 MCP server done
- **COMPATIBILITY.md updated** — MCP-compatible agents section added
- **README updated** — MCP server section added

### Removed
- No features removed (v1.0 is a superset of v0.3.0)

### Migration from v0.3.0
- No breaking changes — all v0.3.0 skills, templates, and scripts are
  backwards compatible
- New error handling and empty state sections are additive
- MCP server is opt-in (does not affect SKILL.md users)
- Re-run `./install.sh /your/project --all` to update installed skills

---

## [0.3.0] - 2026-08-04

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
