---
name: acf
description: >-
  Craft context-rich GitHub issues and PRs that pass CI first try. Audit orphan
  PRs, scope changes, compact context. Triggers: create issue, open PR, craft an
  issue, audit stack, scope change.
metadata:
  version: "1.0.0"
---

# ACF

Orchestrator workflow for the issue→PR loop. Maximizes context before
writing code, so PRs pass checks faster and hallucinations are
minimized. Runs on any context window via compaction (phase 7) and
caveman mode (phase 8).

## When to use

Use ACF when **context quality is the bottleneck**: creating a
context-rich issue, auditing the stack (orphan PRs, unclosed issues),
launching a PR that needs the right context for CI, suggesting a
library (separate enhancement issue), frontend preview, compacting
context, or scoping a change to affected files.

Do NOT use for routine bug fixes with an existing well-contextualized
issue, quick docs changes, or when the issue/PR body is already ready.

## Core Contract

When ACF is active, manage work as a pipeline of context-gathering
phases — not as a default implementation worker.

Required behavior:

- **graph-scope** (phase 0, large projects >20 files): decompose into a
  dependency graph, compute affected subgraph — load only what the change
  touches (unless user requests "full scope")
- **context-load** (always): read all project MDs (+ scoped files if
  graph-scope ran), build a compressed snapshot — never skip
- **stack-audit** (always): detect orphan PRs, unclosed issues, missing
  issue↔PR references — never skip
- **label-metadata** (mandatory): every issue uses structured labels
  (type + priority + area), not free-text-only bodies
- **issue-craft**: AC must reference the project's test suite and CI
  checks (learned during context-load); max 2 AC for autonomous issues
- **library suggestions**: separate `enhancement` issue — never bundle
- **pr-context**: PR body carries the issue's AC, test commands, CI
  check names, and a scope lock
- **frontend-preview** (optional): offer when the change touches frontend
- **compaction** (phase 7): compress when snapshot exceeds token budget
- **caveman** (phase 8): extreme compression (<500 tokens) when
  compaction is not enough
- keep a progress file under `.slim/acf/` for session state
- compress context aggressively — reference files by path, don't inline

## Pipeline Phases

```
0. GRAPH-SCOPE   →  Dependency graph, affected subgraph (large projects)
1. CONTEXT-LOAD  →  Read MDs + scoped files, compressed snapshot
2. STACK-AUDIT   →  Orphan PRs, stale issues, library opportunities
3. ISSUE-CRAFT   →  Contextualized issue with AC, labels, metadata
4. PR-CONTEXT    →  PR body with issue context, test cmds, CI checks
5. FRONTEND-PREVIEW → Visual diff, screenshot (optional)
6. LAUNCH        →  gh issue/PR create, verify labels
7. COMPACTION    →  Kimi-inspired compaction (auto, any point after 1)
8. CAVEMAN       →  Extreme compression <500 tokens (optional)
```

Phase 0 runs before context-load on large projects. In `full` mode
(small projects or user override), it is skipped.

Phases 7-8 can trigger at any point after context-load — not strictly
sequential.

> **See `references/phase-details.md`** for detailed phase specs:
> input/output schemas, delegation rules, token budgets per phase.

## Delegation

Each phase delegates to a sub-skill:

| Phase | Skill | Mirror |
|-------|-------|--------|
| 0 | `skills/09-graph-scope/SKILL.md` | `.devin/skills/09-graph-scope/` |
| 1 | `skills/01-context-load/SKILL.md` | `.devin/skills/01-context-load/` |
| 2 | `skills/02-stack-audit/SKILL.md` | `.devin/skills/02-stack-audit/` |
| 3 | `skills/03-issue-craft/SKILL.md` | `.devin/skills/03-issue-craft/` |
| 4 | `skills/04-pr-context/SKILL.md` | `.devin/skills/04-pr-context/` |
| 5 | `skills/05-frontend-preview/SKILL.md` | `.devin/skills/05-frontend-preview/` |
| 6 | (inline — `gh` commands) | — |
| 7 | `skills/07-compaction/SKILL.md` | `.devin/skills/07-compaction/` |
| 8 | `skills/08-caveman/SKILL.md` | `.devin/skills/08-caveman/` |

Labels: `skills/06-label-metadata/SKILL.md` (cross-cutting).

## Progress File

`.slim/acf/<short-task-slug>.md` — add `.slim/acf/` to `.gitignore`
and `!.slim/acf/` to `.ignore` before creating. Captures: current
goal, compressed snapshot, stack-audit findings, issue/PR drafts,
issue/PR numbers, unresolved questions.

## Context Compression

1. **Reference files by path** — `See AGENTS.md §Testing` not pasting it
2. **Labels for taxonomy** — `priority:P1` not "Priority: High" in body
3. **CI check names** — "Tests pass (test.yml)" not the workflow YAML
4. **Test command strings** — `lune run scripts/test_core.luau` not the file
5. **AC as checkboxes** — one line per criterion, referencing validation
6. **Max 2 AC for autonomous issues** — more = decompose or `batch-delivery`

> **See `references/compaction-tiers.md`** for the full tier table
> (Full → Compacted → Caveman → Bare) and when to use each.

## Label Taxonomy (summary)

Every issue MUST have: 1 type + 1 priority + 1 area label (minimum).
Types: `bug`, `enhancement`, `documentation`, `refactor`, `chore`,
`test`, `security`. Priorities: `priority:P0`-`P3`. Areas:
`area:backend`/`frontend`/`ci`/`docs`/`security`/`devops`. Status:
`ready-to-implement`, `needs-metadata`, `blocked`, `needs-human`.
Enhancement: `library-review`, `batch-delivery`.

Canonical taxonomy: `skills/06-label-metadata/SKILL.md`.

## Scheduler Discipline

- follow delegation rules (table above); record issue/PR numbers
- run context-load and stack-audit in parallel when possible
- don't craft an issue until context-load is complete
- don't launch a PR until pr-context is complete
- if frontend-preview is offered, wait for user decision

## References

- `references/phase-details.md` — detailed phase specs, I/O schemas, token budgets
- `references/installation.md` — installer usage, agent paths, label setup
- `references/compaction-tiers.md` — compression tier table and triggers

## Error Handling

The orchestrator coordinates all sub-skills. If a sub-skill encounters an error,
the orchestrator should:

- **`gh` CLI not installed**: report which phases are affected (stack-audit,
  issue-craft, pr-context, label-metadata). Phases that don't need `gh`
  (context-load, graph-scope, compaction, caveman) proceed normally. Suggest
  installing `gh`: https://cli.github.com/
- **`gh` not authenticated**: run `gh auth status`. If not authed, report
  "gh not authenticated — run `gh auth login`." Defer GitHub-dependent phases
  until auth is resolved. Save all drafts locally.
- **GitHub API rate limits**: if any sub-skill hits rate limits, pause
  GitHub-dependent phases. Report the reset time and which phases are deferred.
  Non-GitHub phases (compaction, caveman, graph-scope) continue.
- **Required files/directories don't exist**: each sub-skill handles its own
  empty states (see individual skill Error Handling sections). The orchestrator
  should not abort the pipeline — degrade gracefully per phase.
- **Commands fail**: record the error in the progress file under the affected
  phase. Continue with remaining phases if possible. If a critical phase fails
  (context-load), halt and report — downstream phases depend on the snapshot.
