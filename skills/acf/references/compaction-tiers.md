# Compaction Tiers

ACF has four compression tiers, each building on the previous. The
orchestrator selects the tier based on the token budget and context
window size.

## Tier Table

| Tier | Phase | Target tokens | Technique | Token savings |
|------|-------|--------------|-----------|---------------|
| Full | 0-6 | ~2000 | Paths, labels, counts, scoped subgraph | ~70% vs traditional |
| Compacted | 7 | ~800 | Head+tail preservation, priority-based, XML-tagged, first-person handoff | ~88% vs traditional |
| Caveman | 8 | <500 | No prose, symbols over words, bare minimum | ~93% vs traditional |
| Bare caveman | 8 (last resort) | ~100 | Only NOW + NEXT + TESTS + CI | ~97% vs traditional |

## When to Use Each Tier

### Full (default)

Use when the context window is large enough to hold the full snapshot
(~2000 tokens). This is the default for most modern agents (Claude
Code, Cursor, Devin, etc. with 100K+ context windows).

- All phases 0-6 run normally
- Snapshot contains paths, labels, counts — not inline file contents
- Graph-scope (phase 0) narrows the scope on large projects

### Compacted (phase 7)

Use when the accumulated context exceeds ~75% of the context window,
or ~2000 tokens / ~8000 chars. Triggers automatically.

- Head+tail preservation: keep the original request (head, max 500 tokens)
  and the most recent phase output (tail, max 1000 tokens) verbatim; compact
  the middle with an elision marker (adapted from Kimi Code PR #1313)
- Priority-based compression: preserve task state, errors, test
  commands, CI checks; compress architecture and conventions
- XML-tagged output: `<current_focus>`, `<stack>`, `<tests>`, `<ci>`,
  `<architecture>`, `<conventions>`, `<completed_phases>`
- First-person handoff: progress file reads as the agent's own notes

Auto-trigger threshold (Kimi's `should_auto_compact`):
```
trigger = token_count >= max_context_size * 0.75
       or token_count + reserved_context_size >= max_context_size
```

### Caveman (phase 8)

Use when the compacted snapshot is still too large, or when the user
explicitly requests extreme compression. Target: <500 tokens.

- No prose — only paths, commands, labels, and numbers
- Symbols over words (`→`, `|`, `#N`)
- Counts not lists (`26 services` not 26 service names)

### Bare caveman (last resort)

Use when even caveman mode is too large. Target: ~100 tokens.

- Only four fields: `NOW + NEXT + TESTS + CI`
- Everything else is dropped
- The agent operates on minimal context — high risk of missing
  nuance, use only when no other option exists

## Degradation Path

```
Full (~2000 tok)
  → Compacted (~800 tok, phase 7)
    → Caveman (<500 tok, phase 8)
      → Bare caveman (~100 tok)
```

Each step is irreversible within a session — once context is
compacted, the original detail is lost. The agent should compact
only when necessary, not proactively.

## Compression Principles (all tiers)

1. **Paths, not contents** — `src/shared/Constants.luau` not the file's code
2. **Commands, not configs** — `lune run scripts/test_core.luau` not the test file
3. **Check names, not YAML** — `test (lune)` not the full workflow
4. **Counts, not lists** — "26 services" not all 26 service names
5. **Labels, not body text** — `priority:P1` not "Priority: High" in body
6. **Max 5 bullets per section** in the snapshot

## Token Estimates

Based on the `chars // 4` heuristic (Kimi CLI's approximation):

| Mode | Chars | Tokens | Savings |
|------|-------|--------|---------|
| Full | ~108K | ~27K | baseline |
| Compacted | ~1.2K | ~300 | 98% |
| Caveman | ~258 | ~64 | 99% |
| Bare | ~106 | ~26 | 99% |

> Note: Full mode measures all SKILL.md content concatenated.
> Compacted/Caveman/Bare are simulated outputs matching the phase 7/8
> design specs. Real-world savings depend on project size. See
> `docs/BENCHMARKS.md` for empirical data.
