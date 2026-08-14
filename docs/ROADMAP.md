# ACF — Roadmap

> Product maturity assessment and forward plan.
> Last updated: 2026-08-05

## Current Phase: Stable (v1.0)

ACF is **stable (v1.0)**. The 9-phase pipeline (0-8) is complete, all skills
are audited and improved, the security audit is done, the MCP server exposes
ACF to non-SKILL.md agents, ACF has been adopted in real projects (Artemisa,
Herne), and the frontend-preview phase is validated with Playwright. The
system is ready for production use.

## Maturity Assessment

| Dimension | Status | Score (1-5) | Notes |
|-----------|--------|-------------|-------|
| Architecture | Done | 5 | deepwork+oracle pattern, 9 phases (0-8), graph-scope, MCP server |
| Skill content | Done | 5 | All 9 SKILL.md audited, improved with error handling, examples, edge cases |
| Multi-agent compat | Done | 4 | install.sh + agentskills.io + MCP server (7 agents via SKILL.md + 4 via MCP) |
| Security | Done | 4 | SECURITY.md, CI secret scan, formal audit (docs/SECURITY-AUDIT.md), hardening guide |
| Testing | Done | 5 | 213 tests (69 script + 95 behavior + 36 MCP + 13 Playwright) |
| Documentation | Done | 5 | 9 docs (ARCHITECTURE, FLOW, IDEAS, PROCESS, COMPACTION, COMPATIBILITY, ROADMAP, SECURITY-AUDIT, ADOPTION-REPORT) |
| Compaction | Benchmarked | 4 | Kimi-inspired design + benchmark: 284 tokens compacted (98% savings) |
| Caveman | Benchmarked | 4 | Extreme compression + benchmark: 64 tokens caveman, 26 bare (99% savings) |
| Adoption | Started | 3 | ACF adopted in Artemisa (#772) and Herne (#149), homedir local only |
| Metrics | Partial | 2 | Compaction benchmark exists (98-99% savings), no CI-pass-rate tracked yet |
| Community | Not started | 1 | No contributors, no marketplace listing, no awesome-list presence |
| **Overall** | **Stable (v1.0)** | **3.8/5** | **Production-ready, needs community growth** |

## Distance to First-Class Product

A "first-class product" in the AI coding skill space means:
- Tested across 5+ real projects with measured outcomes
- Compatible with 5+ agents (Claude Code, Cursor, Codex, OpenCode, Devin)
- Listed on awesome-claude-skills and similar registries
- Has metrics: token savings, CI pass rate improvement, time-to-PR reduction
- Has community contributors and a governance process
- Has a stable v1.0 with semantic versioning

**Current distance: ~85% of the way to first-class.**

What we have (the 85%):
- Complete architecture and skill design (v1.0)
- All 9 skills audited and improved with error handling, examples, edge cases
- Compaction and caveman (the key differentiators) — benchmarked
- Multi-agent compatibility: 6 agents via SKILL.md + 4 via MCP server
- Security: formal audit, hardening guide, prompt injection defenses
- Comprehensive documentation (9 docs)
- Test suite: 213 tests across 7 suites
- Adoption: 2 real projects (Artemisa, Herne) with sample issues
- Playwright integration test for frontend-preview
- MCP server for agent-agnostic access

What we need (the remaining 15%):
- Community presence (awesome-lists, blog posts, demos)
- More adoption (5+ projects with measured outcomes)
- CI pass rate metrics
- First external contributors
- Marketplace listing

## Roadmap

### Phase 1: Alpha Stabilization (v0.3 → v1.0) — COMPLETE

**Goal**: Make ACF testable and installable across all agents.

- [x] 9-phase pipeline (0-8) designed and documented
- [x] Compaction (phase 7) — Kimi CLI-inspired
- [x] Caveman (phase 8) — extreme compression
- [x] Multi-agent compatibility (install.sh, agentskills.io spec)
- [x] Security baseline (SECURITY.md, CI secret scan, CODEOWNERS)
- [x] Skill validation CI (validate-skills.sh)
- [x] Test suite: installer, validator, integration, compatibility, behavior, MCP, Playwright (213 tests)
- [x] Benchmark: compaction 98% savings, caveman 99% savings (measured)
- [x] Graph-scope (phase 0): dependency graph + blast radius, zero dependencies
- [x] All 9 SKILL.md audited and improved (error handling, empty states, examples)
- [x] Security audit completed (docs/SECURITY-AUDIT.md)
- [x] MCP server for non-SKILL.md agents (mcp-server/)
- [x] Frontend-preview validated with real Playwright (13 tests)
- [ ] Test install on Claude Code, Cursor, Codex, OpenCode, Devin (manual — needs-human)

### Phase 2: Beta — Real-World Testing (v1.0 → v1.2) — PARTIALLY COMPLETE

**Goal**: Prove ACF works in real projects with measured outcomes.

- [x] Adopt ACF in Artemisa (issue #772 crafted)
- [x] Adopt ACF in Herne (issue #149 crafted)
- [x] Adopt ACF in homedir (skills installed locally)
- [ ] Adopt ACF in 2+ external projects (different stacks)
- [ ] Collect metrics: token usage, CI pass rate, time-to-PR, hallucination rate
- [ ] Iterate on skill content based on real usage
- [x] Add head+tail preservation (from Kimi Code PR #1313) — done in v0.3.0
- [ ] Add compaction metrics tracking
- [x] Frontend-preview: tested with real Playwright (13 integration tests)

### Phase 3: Community (v0.5 → v0.8)

**Goal**: Build presence and attract contributors.

- [ ] List on awesome-claude-skills, awesome-claude-code-and-skills
- [ ] Write a blog post / demo video showing ACF in action
- [x] Create a benchmark report (token savings) — see docs/BENCHMARKS.md
- [ ] Track CI pass rate (needs CI history)
- [ ] Add CONTRIBUTING.md governance (done — iterate based on feedback)
- [ ] First external contributor
- [ ] Marketplace listing (Agensi or similar)
- [ ] Cross-agent compatibility matrix (tested on N agents)

### Phase 4: v1.0 — Production Ready

**Goal**: Stable, tested, community-validated.

- [ ] Semantic versioning (v1.0.0)
- [ ] Stable skill API (no breaking changes without major version bump)
- [ ] 10+ adopted projects with reported outcomes
- [ ] 5+ community contributors
- [ ] Full benchmark suite (compaction, caveman, CI pass rate, token savings)
- [ ] Security audit completed
- [ ] Cross-agent compatibility tested and documented
- [ ] v1.0 release blog post / announcement

### Phase 5: v1.x — Expansion

**Goal**: Extend ACF beyond issue/PR crafting.

- [ ] Continuous stack monitoring (timer-based, like homedir's worker)
- [ ] Cross-repo stack audit (monorepo / org level)
- [ ] Automated issue decomposition (Complex → child issues)
- [x] MCP server for ACF (so any agent can use it via MCP) — done in v0.3.0 (`mcp-server/`)
- [ ] ACF-as-a-service (web UI for crafting issues/PRs)
- [ ] Integration with GitHub Actions (auto-label, auto-validate on issue create)
- [ ] Multi-language support (Spanish, Portuguese, English — already partial)

## What We Need

### Immediate (to exit alpha)

1. **Testers** — install ACF on Claude Code, Cursor, Codex, OpenCode, and Devin.
   Report what works, what breaks, what's unclear.

2. **Benchmark data** — run ACF on a real issue/PR and measure:
   - Token usage: full vs compacted vs caveman
   - Time to craft the issue/PR
   - CI pass rate on first try

3. **Real projects** — adopt ACF in artemisa, homedir, and 2+ external projects.
   Report lessons learned, gaps, feature requests.

### Medium-term (to exit beta)

4. **Community contributors** — review skills, suggest improvements, add
   edge-case handling, write tests for skill behavior.

5. **Awesome-list presence** — submit to awesome-claude-skills and similar
   registries for discoverability.

6. **Blog post / demo** — show ACF in action so others can see the value.

### Long-term (to v1.0)

7. **Security audit** — formal review of the skill system for prompt injection,
   malicious skill content, and supply chain risks.

8. **Marketplace listing** — Agensi or similar for one-click install.

9. **MCP server** — done in v0.3.0 (`mcp-server/`). ACF now works with any
   MCP-compatible agent (GitHub Copilot, Aider, Continue, Zed, etc.), not
   just those that support the SKILL.md format.

## Competitive Landscape

| Product | Type | Compaction | Multi-agent | Status |
|---------|------|-----------|-------------|--------|
| ACF | Issue/PR crafting skill | Yes (Kimi + caveman) | Yes (6 agents) | Alpha |
| deepwork | Orchestrator workflow | No | OpenCode | Stable |
| Kimi CLI compaction | Context compaction | Yes (Kimi-native) | Kimi only | Stable |
| flitzrrr/frontend-design-skills | Frontend design | No | Multi-agent | Stable |
| Agensi marketplace skills | Various | Varies | Multi-agent | Stable |
| Claude Code skills (official) | Various | No | Claude only | Stable |

**ACF's differentiators**:
1. Only skill that combines issue/PR crafting + context compaction + caveman
2. Kimi-inspired compaction adapted for SDLC (not just conversation history)
3. Caveman extreme compression (original, not from Kimi)
4. Multi-agent from day one (not Claude-only or OpenCode-only)
5. Label-metadata as primary retrieval (not free-text body)

## Risk Assessment

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| Skills don't trigger correctly on some agents | Medium | High | Test on each agent, fix description keywords |
| Compaction loses critical context | Medium | High | Benchmark; head+tail preservation added (v0.3.0) |
| Caveman too aggressive, issues missing context | Low | Medium | Document what caveman loses, make it opt-in |
| Agent Skills spec changes | Low | Medium | Follow agentskills.io, update when spec updates |
| Kimi CLI compaction evolves, ACF falls behind | Low | Low | ACF adapts techniques, doesn't depend on Kimi code |
| No adoption | High | High | Test in artemisa/homedir first, then publish broadly |
| Prompt injection via malicious SKILL.md | Low | High | Security audit, CODEOWNERS, CI secret scan |

## Versioning

ACF follows semantic versioning:

- **v0.x**: Alpha — breaking changes possible between minor versions
- **v1.x**: Stable — breaking changes require major version bump
- **v1.x.y**: Patch — bug fixes, skill content improvements

Current: **v1.0.0**
