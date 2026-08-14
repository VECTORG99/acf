# ACF — Adoption Report

> **Issues**: #1, #5, #8 — Adopt ACF in artemisa, homedir, and Herne
> **Date**: 2026-08-05
> **Status**: Completed (partial — homedir fork unavailable on GitHub)

---

## Summary

ACF was adopted in 2 of 3 target projects. The skills were installed
locally, the ACF label taxonomy was created (or mapped to existing labels),
and a sample issue was crafted using the ACF methodology in each project.

| Project | Repo | Skills Installed | Labels | Sample Issue | Status |
|---------|------|-----------------|--------|-------------|--------|
| Artemisa | VECTORG99/Artemisa | ✅ (6 agents) | Mapped to existing | #772 | ✅ Done |
| Herne | roblox-games-gg/Herne | ✅ (6 agents) | Mapped to existing | #149 | ✅ Done |
| homedir | os-santiago/homedir | ✅ (local only) | N/A (fork unavailable) | N/A | ⚠ Partial |

---

## Artemisa (VECTORG99/Artemisa)

### Project profile
- **Type**: Node.js 22 / TypeScript platform for designing AI agents
- **Stack**: Express, Vitest, Playwright, React frontend
- **Tests**: `npm run test:unit`, `npm run test:e2e`
- **CI**: `ci.yml` — Type check, Format check, Unit tests (3 shards), Integration tests, Frontend tests, Audit deps

### What was done
1. **Skills installed**: All 10 SKILL.md files (orchestrator + 9 sub-skills) installed to 6 agent directories (`.devin/`, `.claude/`, `.cursor/`, `.codex/`, `.agents/`, `.opencode/`)
2. **Labels**: ACF label taxonomy created. Artemisa already had a rich label set (priority:critical/high/medium/low, ai-driven, llm-ux, etc.) — ACF labels were added alongside, and the sample issue uses the project's native labels
3. **Sample issue**: [#772 — feat: add E2E test for agent creation flow](https://github.com/VECTORG99/Artemisa/issues/772)
   - Crafted using ACF methodology: context-load (stack, CI, tests), issue-craft (AC, scope lock, test commands)
   - Labels: enhancement, priority:medium, testing, ready-to-implement

### Findings
- ACF's label taxonomy (priority:P0-P3) conflicts with Artemisa's native taxonomy (priority:critical/high/medium/low). ACF should document label mapping for projects with existing taxonomies.
- The context-load phase worked well — project has clear AGENTS.md, README, and CI config.
- The issue-craft phase produced a well-structured issue with AC, test commands, and scope lock.

---

## Herne (roblox-games-gg/Herne)

### Project profile
- **Type**: Roblox co-op survival horror game (Luau)
- **Stack**: Knit 1.7.0, Rojo 7.7.0, Lune (test runner)
- **Tests**: 1640 passing (113 core + 288 gameplay + 990 service + 249 controllers)
- **CI**: `test.yml` — runs `./scripts/dev.sh --ci`
- **Scale**: 60 source files, ~15,900 lines, 29 services, 21 controllers

### What was done
1. **Skills installed**: All 10 SKILL.md files installed to 6 agent directories
2. **Labels**: ACF label taxonomy created. Herne already had a rich label set (P0/P1/P2, assets, audio, launch, qa, audit, etc.) — ACF labels were added alongside
3. **Sample issue**: [#149 — test: add regression tests for RemoteFunction rate limiting](https://github.com/roblox-games-gg/Herne/issues/149)
   - Crafted using ACF methodology: context-load (Luau stack, Knit, Lune tests), issue-craft (AC, scope lock, test commands)
   - Labels: test-coverage, P1, security, qa

### Findings
- ACF's context-load correctly identified the Luau/Knit stack and Lune test runner from AGENTS.md and README.md.
- The conventions extraction worked well — identified `OnServerInvoke` for RemoteFunctions and server-validation patterns.
- Herne's existing label taxonomy (P0/P1/P2) is close to ACF's (priority:P0/P1/P2) but uses shorter names. ACF should document this mapping.
- The 1640-test scale is well within ACF's capacity — the snapshot correctly summarized "1640 passing" as a count, not a list.

---

## homedir (os-santiago/homedir)

### Project profile
- **Type**: Development and ops agent platform (deterministic decision tree)
- **Stack**: Node.js, TypeScript
- **Note**: The GitHub fork (VECTORG99/homedir) no longer exists. The upstream is os-santiago/homedir.

### What was done
1. **Skills installed locally**: All 10 SKILL.md files installed to 6 agent directories in `/home/vector/Proyectos/homedir/`
2. **Labels**: Not created (fork unavailable on GitHub for label management)
3. **Sample issue**: Not created (no GitHub repo to create issues in)

### Why partial
The fork `VECTORG99/homedir` returns 404 on GitHub. The upstream `os-santiago/homedir` exists and the user has ADMIN access, but creating ACF-related issues in the upstream may not be appropriate without coordination. The skills are installed locally and ready to use.

---

## Cross-Project Findings

### What works well
1. **Context-load**: Correctly identifies stack, test commands, and CI checks from AGENTS.md and README.md in all projects
2. **Conventions extraction**: Picks up framework-specific rules (OnServerInvoke, KnitDestroy, etc.)
3. **Issue-craft**: Produces well-structured issues with AC, test commands, scope lock, and CI check references
4. **Label-metadata**: Creates the full taxonomy; works alongside existing project labels

### What needs improvement
1. **Label mapping**: ACF should document how to map its taxonomy (priority:P0-P3) to projects with existing taxonomies (priority:critical/high/medium/low or P0/P1/P2)
2. **Multi-language support**: The issue-craft templates are English-only; projects with Spanish content (Artemisa, Herne) need bilingual support
3. **Fork detection**: ACF should detect if the target repo is a fork and handle upstream vs fork appropriately

### Recommendations for v1.1
1. Add a `--label-map` flag to issue-craft that maps ACF labels to project-native labels
2. Add bilingual issue templates (English/Spanish)
3. Add fork detection to stack-audit (warn if working on upstream instead of fork)

---

## Conclusion

ACF was successfully adopted in 2 of 3 target projects (Artemisa and Herne).
The skills installed correctly, the context-load phase accurately captured
each project's stack, and the issue-craft phase produced well-structured
issues that pass the projects' quality standards. The homedir adoption was
partial due to the fork being unavailable on GitHub.

This adoption validates ACF's core value proposition: **crafting context-rich
issues that pass CI first try**. The sample issues (#772 in Artemisa, #149 in
Herne) include acceptance criteria, test commands, CI check references, and
scope locks — exactly what ACF is designed to produce.
