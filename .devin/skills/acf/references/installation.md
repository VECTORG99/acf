# Installation

How to install ACF into a target project for one or more AI coding
agents.

## Universal Installer (recommended)

`install.sh` auto-detects which agent directories exist and installs
to all of them:

```bash
./install.sh /target/project
```

Install to ALL supported agents (creating directories as needed):

```bash
./install.sh /target/project --all
```

Install to a specific agent only:

```bash
./install.sh /target/project --agent claude
```

Supported agents: `devin`, `claude`, `cursor`, `codex`, `agents`,
`opencode`.

## Manual Installation

**Devin:**
```bash
cp -r .devin/skills/* /target/project/.devin/skills/
```

**Claude Code / Cursor / Codex / OpenCode / OpenClaw:**
```bash
cp -r .devin/skills/acf /target/project/.claude/skills/
cp -r skills/* /target/project/.claude/skills/
```

Replace `.claude/skills/` with the appropriate path for your agent
(see the path table below).

## Installation Paths

Each agent loads skills from a specific directory inside the target
project:

| Agent | Skill directory (relative to project root) |
|-------|-------------------------------------------|
| Devin | `.devin/skills/` |
| Claude Code | `.claude/skills/` |
| Cursor | `.cursor/skills/` (also reads `.claude/skills/`) |
| Codex CLI | `.codex/skills/` |
| OpenCode | `.opencode/skills/` |
| OpenClaw | `.agents/skills/` |

## Label Setup

After installing the skills, create the canonical labels in the target
repo. See `skills/06-label-metadata/SKILL.md` for the full label
creation commands (`gh label create ...`).

Every issue and PR MUST use structured labels:
- 1 type label (bug, enhancement, documentation, refactor, chore, test, security)
- 1 priority label (priority:P0 through priority:P3)
- 1 area label (area:backend, area:frontend, area:ci, area:docs, area:security, area:devops)

Minimum 3 labels per issue.

## What Gets Installed

ACF ships an orchestrator (`acf/`) plus 9 sub-skills:

```
skills/
├── acf/                    # Orchestrator (lean body + references/)
│   ├── SKILL.md
│   └── references/
│       ├── phase-details.md
│       ├── installation.md
│       └── compaction-tiers.md
├── 01-context-load/        # Phase 1: read MDs, build snapshot
├── 02-stack-audit/         # Phase 2: audit open stack
├── 03-issue-craft/         # Phase 3: craft contextualized issue
├── 04-pr-context/          # Phase 4: build PR body
├── 05-frontend-preview/    # Phase 5: visual diff (optional)
├── 06-label-metadata/      # Cross-cutting: label taxonomy
├── 07-compaction/          # Phase 7: Kimi-inspired compaction
├── 08-caveman/             # Phase 8: extreme compression
└── 09-graph-scope/         # Phase 0: dependency graph + blast radius
```

Total: 10 SKILL.md files per agent (1 orchestrator + 9 sub-skills).
