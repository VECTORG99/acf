# Phase Details

Detailed reference for each ACF pipeline phase. The orchestrator
SKILL.md loads this file on demand when it needs the full phase
specification — input/output schemas, delegation rules, and token
budgets.

## Phase 0: Graph-Scope (auto, large projects)

**Delegates to**: `skills/09-graph-scope/SKILL.md`

**When**: project has >20 source files, or user asks "what's affected
by changing X?", "map the dependencies", "scope this change".

**Input**: project root path, change target (file or description).

**Process**:
1. Detect languages by extension frequency
2. Extract imports per file using grep (language-specific patterns)
3. Resolve import strings to file paths
4. Build adjacency list (`imports` + `imported_by` edges)
5. Forward traversal (blast radius): what depends on the changed file?
6. Backward traversal (context scope): what does the changed file depend on?

**Output**: scoped file list written to `.slim/acf/graph-scope-directive.md`:
- Blast radius (forward traversal, 3 hops)
- Context scope (backward traversal, full depth)
- Test files in scope
- Hub nodes in blast radius (high-risk flags)
- Scope mode + reduction percentage

**Scope modes**:
- `scoped` (default for >20 files): load only affected subgraph + all MDs
- `full` (default for ≤20 files, or user override "full scope"): load everything
- `manual`: user specifies the file list

**Token budget**: ~1K input (source scan), ~200 output (scoped file list).

**Skip condition**: `full` mode — graph-scope is skipped, context-load
reads everything.

## Phase 1: Context-Load

**Delegates to**: `skills/01-context-load/SKILL.md`

**When**: always — never skip. Runs after graph-scope (if scoped) or
directly (if full mode).

**Input**: project root, optional scoped file list from graph-scope.

**Process**: read in order (skip missing):
1. `AGENTS.md` — workflow, conventions, file reference
2. `ARCHITECTURE.md` / `docs/ARCHITECTURE.md` — architecture decisions
3. `docs/DEVELOPMENT.md` — dev guide, test commands
4. `docs/ACCEPTANCE_CRITERIA.md` (or equivalent) — AC patterns
5. `.github/ISSUE_TEMPLATE/*` — issue templates
6. `.github/PULL_REQUEST_TEMPLATE/*` — PR templates
7. `.github/workflows/*` — CI check names (for AC and PR body)
8. `README.md` — project snapshot

If scoped: read only files in the graph-scope subgraph + all MDs (MDs
always load — they contain conventions and AC patterns).

**Output**: compressed context snapshot written to the progress file.
Reference files by path only — never inline full contents.

**Token budget**: ~2K input (MDs are read, not pasted), ~500 output
(snapshot).

## Phase 2: Stack-Audit

**Delegates to**: `skills/02-stack-audit/SKILL.md`

**When**: always — never skip. Runs after context-load.

**Input**: context snapshot, `gh` CLI access.

**Checks**:
- Open PRs that reference no issue (orphan PRs)
- Issues marked "ready" or "in-progress" with no open PR (stale issues)
- PRs merged but issue still open (close gap)
- Issues closed but no merged PR (escaped issues)
- Library opportunities: if a dependency could simplify the solution,
  flag it for a separate enhancement issue

**Commands**:
```bash
gh pr list --state open --json number,title,headRefName,body
gh issue list --state open --json number,title,labels,body
gh pr list --state merged --json number,title,body --limit 20
```

**Output**: findings list (orphan PRs, stale issues, escaped issues,
library opportunities).

**Token budget**: ~500 input (gh JSON output), ~300 output (findings).

## Phase 3: Issue-Craft

**Delegates to**: `skills/03-issue-craft/SKILL.md`

**When**: after stack-audit, when the user wants to create an issue.

**Input**: context snapshot, stack-audit findings.

**Every crafted issue MUST have**:
- **Title**: `<type>: <description>` (type = feat/fix/docs/refactor/chore/test/security)
- **Labels**: type label + priority label + area label (from label-metadata)
- **Body sections** (compressed, not verbose):
  - Summary (1-2 sentences)
  - Context (links to architecture files, not inline)
  - Affected files (best guess, paths only)
  - Acceptance criteria (checkboxes, referencing test commands and CI checks)
  - Validation command (the exact command to verify)
  - Complexity (Simple/Medium/Complex)
- **Metadata over text**: use labels for type/priority/area; keep body minimal

**Library suggestions**: if stack-audit found a library opportunity:
- Create a **separate** issue with label `enhancement` and `library-review`
- Reference it from the main issue: `Related: #NN (library review)`

**Max 2 AC for autonomous issues** — more than 2 = decompose or add
`batch-delivery` label.

**Token budget**: ~800 input (snapshot + findings), ~400 output (issue body).

## Phase 4: PR-Context

**Delegates to**: `skills/04-pr-context/SKILL.md`

**When**: before launching a PR, after the code changes are made.

**Input**: issue context, context snapshot, diff.

**The PR body MUST carry**:
- `Closes #N` (or `Refs #N` if not closing)
- Acceptance criteria copied from the issue, each with a checkbox
- Test commands that were run (from context-load)
- CI check names that are expected to pass (from context-load)
- Scope lock: confirm the PR doesn't exceed the issue scope

**Token budget**: ~600 input (issue + snapshot), ~400 output (PR body).

## Phase 5: Frontend-Preview (optional)

**Delegates to**: `skills/05-frontend-preview/SKILL.md`

**When**: the change touches frontend files. Requires user opt-in.

**Input**: diff, dev server URL, affected routes.

**Process**:
- Launch local dev server (if running) at the affected route
- Visual diff: before/after comparison (like git red/green but on the web)
- Optional screenshot for vision-model review

**Token budget**: ~500 input (diff + routes), ~300 output (visual diff
report). Screenshots are attachments, not tokens.

## Phase 6: Launch

**When**: issue or PR is ready to create.

**Commands**:
```bash
gh issue create --title "..." --body "..." --label "..." --label "..."
gh pr create --title "..." --body "..." --base main
```

**Post-launch**:
- Verify labels were applied
- Update progress file with issue/PR numbers

## Phase 7: Compaction (auto/optional)

**Delegates to**: `skills/07-compaction/SKILL.md`

**When**: context snapshot exceeds the token budget (~2000 tokens or
~8000 chars). Can trigger at any point after context-load.

**Techniques** (adapted from Kimi CLI):
- **Head+tail preservation**: keep the original request (head, max 500
  tokens) and the most recent phase output (tail, max 1000 tokens) verbatim;
  compact the middle with an elision marker (adapted from Kimi Code PR #1313)
- **Priority-based compression**: preserve current task state, errors, test
  commands, CI check names; compress architecture and conventions
- **XML-tagged output**: `<current_focus>`, `<stack>`, `<tests>`, `<ci>`,
  `<architecture>`, `<conventions>`, `<completed_phases>`
- **First-person handoff**: the compacted progress file reads as the agent's
  own working notes, not a third-party report

**Auto-trigger threshold** (following Kimi's `should_auto_compact`):
```
trigger = token_count >= max_context_size * 0.75
       or token_count + reserved_context_size >= max_context_size
```

**Manual trigger**: `"compact context — keep the stack-audit findings"`

**Token budget**: ~2K input (full snapshot), ~800 output (compacted).

## Phase 8: Caveman (optional, extreme)

**Delegates to**: `skills/08-caveman/SKILL.md`

**When**: compacted snapshot (from phase 7) is still too large, or user
explicitly requests extreme compression. Target: under 500 tokens.

**Principles**:
- No prose — only paths, commands, labels, and numbers
- Symbols over words (`→`, `|`, `#N`)
- Counts not lists (`26 services` not 26 service names)
- Bare caveman last resort: only `NOW + NEXT + TESTS + CI` (~100 tokens)

**Degradation path**:
```
Full (~2000 tok) → Compacted (~800 tok, phase 7) → Caveman (<500 tok, phase 8) → Bare caveman (~100 tok)
```

**Token budget**: ~800 input (compacted), ~500 output (caveman), ~100
(bare caveman).
