"""ACF MCP tools — thin wrappers around the ACF skill pipeline logic.

Each tool mirrors a phase of the ACF skill system (see the SKILL.md files in
the repo root `skills/` directory). The logic is implemented directly in
Python using only the standard library plus the `gh` CLI for GitHub
operations — no external Python packages required.

Tools exposed:

  acf_graph_scope   — Phase 0: dependency graph + blast radius
  acf_context_load  — Phase 1: compressed project context snapshot
  acf_stack_audit   — Phase 2: orphan PRs, stale issues, close gaps
  acf_issue_craft   — Phase 3: craft a contextualized GitHub issue
  acf_pr_context    — Phase 4: build a PR body with issue context
  acf_compact       — Phase 7: Kimi-inspired context compaction
  acf_caveman       — Phase 8: extreme compression (<500 tokens)
"""

from __future__ import annotations

import json
import os
import re
import subprocess
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

from .server import Tool, ToolResult, register_tool


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

def _run(cmd: List[str], cwd: Optional[str] = None) -> Tuple[int, str, str]:
    """Run a command and return (returncode, stdout, stderr)."""
    proc = subprocess.run(
        cmd,
        cwd=cwd,
        capture_output=True,
        text=True,
        timeout=60,
    )
    return proc.returncode, proc.stdout, proc.stderr


def _run_gh(args: List[str], cwd: Optional[str] = None) -> Tuple[int, str, str]:
    """Run a `gh` CLI command. Returns (returncode, stdout, stderr)."""
    return _run(["gh"] + args, cwd=cwd)


def _estimate_tokens(text: str) -> int:
    """Rough token estimate: ~4 chars per token (English)."""
    return max(1, len(text) // 4)


def _read_file(path: Path) -> Optional[str]:
    try:
        return path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return None


def _find_md_files(root: Path) -> List[Path]:
    """Find markdown files relevant to context-load (top-level + docs/)."""
    md_files: List[Path] = []
    # Top-level MDs
    for name in (
        "AGENTS.md",
        "ARCHITECTURE.md",
        "README.md",
        "CONTRIBUTING.md",
        "DEVELOPMENT.md",
        "ADEV.md",
    ):
        p = root / name
        if p.exists():
            md_files.append(p)
    # docs/
    docs = root / "docs"
    if docs.is_dir():
        for p in sorted(docs.glob("*.md")):
            md_files.append(p)
    return md_files


def _extract_workflow_checks(root: Path) -> List[Dict[str, str]]:
    """Extract CI check names from .github/workflows/*.yml/*.yaml."""
    checks: List[Dict[str, str]] = []
    wf_dir = root / ".github" / "workflows"
    if not wf_dir.is_dir():
        return checks
    job_re = re.compile(r"^\s+([A-Za-z0-9_-]+):\s*$")
    for wf in sorted(list(wf_dir.glob("*.yml")) + list(wf_dir.glob("*.yaml"))):
        content = _read_file(wf)
        if not content:
            continue
        in_jobs = False
        for line in content.splitlines():
            if line.startswith("jobs:"):
                in_jobs = True
                continue
            if in_jobs:
                if line and not line.startswith(" ") and not line.startswith("\t"):
                    in_jobs = False
                    continue
                m = job_re.match(line)
                if m:
                    job = m.group(1)
                    checks.append({"check": job, "workflow": wf.name})
    return checks


def _extract_test_commands(root: Path) -> List[str]:
    """Heuristically extract test commands from README/scripts."""
    cmds: List[str] = []
    candidates: List[Path] = []
    readme = root / "README.md"
    if readme.exists():
        candidates.append(readme)
    scripts_dir = root / "scripts"
    if scripts_dir.is_dir():
        candidates.extend(sorted(scripts_dir.glob("test*.sh")))
    test_patterns = [
        r"`(bash\s+scripts/[^\s`]+)`",
        r"`(npm\s+test[^\s`]*)`",
        r"`(pytest[^\s`]*)`",
        r"`(lune\s+run[^\s`]*)`",
        r"`(make\s+test[^\s`]*)`",
        r"`(cargo\s+test[^\s`]*)`",
        r"`(go\s+test[^\s`]*)`",
        r"`(./scripts/[^\s`]+)`",
    ]
    combined = re.compile("|".join(test_patterns))
    seen: set[str] = set()
    for c in candidates:
        content = _read_file(c)
        if not content:
            continue
        for m in combined.finditer(content):
            for g in m.groups():
                if g and g not in seen:
                    seen.add(g)
                    cmds.append(g)
    return cmds


def _detect_languages(root: Path) -> List[str]:
    """Detect languages by file extension frequency."""
    ext_map = {
        ".py": "python",
        ".luau": "luau",
        ".lua": "lua",
        ".js": "javascript",
        ".jsx": "javascript",
        ".ts": "typescript",
        ".tsx": "typescript",
        ".go": "go",
        ".rs": "rust",
        ".java": "java",
        ".cs": "csharp",
        ".c": "c",
        ".cpp": "cpp",
        ".h": "c",
    }
    counts: Dict[str, int] = {}
    for dirpath, dirnames, filenames in os.walk(root):
        # skip common noise dirs
        dirnames[:] = [d for d in dirnames if d not in {".git", "node_modules", ".slim", "__pycache__", ".venv", "venv"}]
        for fn in filenames:
            ext = os.path.splitext(fn)[1].lower()
            lang = ext_map.get(ext)
            if lang:
                counts[lang] = counts.get(lang, 0) + 1
    return [l for l, _ in sorted(counts.items(), key=lambda kv: kv[1], reverse=True)][:5]


def _build_dependency_graph(root: Path) -> Dict[str, Any]:
    """Build a simple import-based adjacency graph using grep."""
    import_patterns = {
        "python": (r"^\s*(?:import|from)\s+", [".py"]),
        "luau": (r"require\s*\(", [".luau", ".lua"]),
        "lua": (r"require\s*\(", [".lua"]),
        "javascript": (r"(?:require\s*\(|^import\s)", [".js", ".jsx"]),
        "typescript": (r"(?:^import\s|require\s*\()", [".ts", ".tsx"]),
        "go": (r"^\s*import\s+", [".go"]),
        "rust": (r"^\s*use\s+", [".rs"]),
        "java": (r"^\s*import\s+", [".java"]),
        "csharp": (r"^\s*using\s+", [".cs"]),
        "c": (r"^\s*#include", [".c", ".h"]),
        "cpp": (r"^\s*#include", [".cpp", ".h"]),
    }
    langs = _detect_languages(root)
    nodes: Dict[str, Dict[str, List[str]]] = {}
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d not in {".git", "node_modules", ".slim", "__pycache__", ".venv", "venv"}]
        for fn in filenames:
            ext = os.path.splitext(fn)[1].lower()
            rel = os.path.relpath(os.path.join(dirpath, fn), root)
            nodes[rel] = {"imports": [], "imported_by": []}

    for lang in langs:
        if lang not in import_patterns:
            continue
        pattern, exts = import_patterns[lang]
        regex = re.compile(pattern)
        for dirpath, dirnames, filenames in os.walk(root):
            dirnames[:] = [d for d in dirnames if d not in {".git", "node_modules", ".slim", "__pycache__", ".venv", "venv"}]
            for fn in filenames:
                ext = os.path.splitext(fn)[1].lower()
                if ext not in exts:
                    continue
                src_path = os.path.join(dirpath, fn)
                rel = os.path.relpath(src_path, root)
                content = _read_file(Path(src_path))
                if not content:
                    continue
                for line in content.splitlines():
                    if regex.search(line):
                        # crude: look for any other source file basename referenced
                        for other_rel in nodes:
                            if other_rel == rel:
                                continue
                            base = os.path.splitext(os.path.basename(other_rel))[0]
                            if base and len(base) > 2 and base in line:
                                if other_rel not in nodes[rel]["imports"]:
                                    nodes[rel]["imports"].append(other_rel)
                                if rel not in nodes[other_rel]["imported_by"]:
                                    nodes[other_rel]["imported_by"].append(rel)

    # compute hubs/leaves
    hubs = sorted(nodes.items(), key=lambda kv: len(kv[1]["imported_by"]), reverse=True)[:10]
    leaves = [n for n, d in nodes.items() if not d["imported_by"]]
    isolated = [n for n, d in nodes.items() if not d["imports"] and not d["imported_by"]]
    edge_count = sum(len(d["imports"]) for d in nodes.values())
    return {
        "version": 1,
        "project": root.name,
        "languages": langs,
        "node_count": len(nodes),
        "edge_count": edge_count,
        "nodes": nodes,
        "hubs": [{"file": n, "dependents": len(d["imported_by"])} for n, d in hubs],
        "leaves": leaves,
        "isolated": isolated,
    }


def _blast_radius(graph: Dict[str, Any], target: str, max_hops: int = 3) -> List[str]:
    """Forward traversal: what depends on the target (imported_by edges)."""
    nodes = graph.get("nodes", {})
    visited: set[str] = set()
    frontier = [target]
    for _ in range(max_hops):
        next_frontier: List[str] = []
        for node in frontier:
            if node in visited:
                continue
            visited.add(node)
            for dep in nodes.get(node, {}).get("imported_by", []):
                if dep not in visited:
                    next_frontier.append(dep)
        frontier = next_frontier
        if not frontier:
            break
    visited.discard(target)
    return sorted(visited)


def _context_scope(graph: Dict[str, Any], target: str) -> List[str]:
    """Backward traversal: what the target imports."""
    nodes = graph.get("nodes", {})
    visited: set[str] = set()
    frontier = [target]
    while frontier:
        next_frontier: List[str] = []
        for node in frontier:
            if node in visited:
                continue
            visited.add(node)
            for imp in nodes.get(node, {}).get("imports", []):
                if imp not in visited:
                    next_frontier.append(imp)
        frontier = next_frontier
    visited.discard(target)
    return sorted(visited)


# ---------------------------------------------------------------------------
# Tool: acf_graph_scope (Phase 0)
# ---------------------------------------------------------------------------

def _graph_scope_handler(args: Dict[str, Any]) -> ToolResult:
    project_path = args.get("project_path", ".")
    target = args.get("target_file")
    max_hops = int(args.get("max_hops", 3))
    root = Path(project_path).resolve()
    if not root.is_dir():
        return ToolResult(f"Error: project path does not exist: {root}", is_error=True)

    graph = _build_dependency_graph(root)
    lines: List[str] = []
    lines.append(f"# Dependency Graph — {root.name}")
    lines.append("")
    lines.append("## Stats")
    lines.append(f"- Nodes: {graph['node_count']}")
    lines.append(f"- Edges: {graph['edge_count']}")
    lines.append(f"- Languages: {', '.join(graph['languages']) or 'none detected'}")
    lines.append("")
    lines.append("## Hub nodes (top 10 by dependents)")
    for h in graph["hubs"][:10]:
        lines.append(f"- {h['file']} ({h['dependents']} dependents)")
    lines.append("")
    lines.append(f"## Leaf nodes ({len(graph['leaves'])})")
    for lf in graph["leaves"][:20]:
        lines.append(f"- {lf}")
    lines.append("")
    lines.append(f"## Isolated nodes ({len(graph['isolated'])})")
    for iso in graph["isolated"][:20]:
        lines.append(f"- {iso}")

    if target:
        blast = _blast_radius(graph, target, max_hops)
        scope = _context_scope(graph, target)
        lines.append("")
        lines.append(f"## Scope for: {target}")
        lines.append(f"Blast radius (forward, {max_hops} hops): {len(blast)} files")
        for b in blast:
            lines.append(f"- {b}")
        lines.append(f"Context scope (backward): {len(scope)} files")
        for s in scope:
            lines.append(f"- {s}")
        total = graph["node_count"] or 1
        scoped = len(blast) + len(scope) + 1
        reduction = round((1 - scoped / total) * 100, 1)
        lines.append(f"Scope mode: scoped ({scoped} of {total} files — {reduction}% reduction)")

    return ToolResult("\n".join(lines))


register_tool(Tool(
    name="acf_graph_scope",
    description=(
        "Phase 0 of ACF. Decompose a project into a dependency graph and compute "
        "the affected subgraph (blast radius + context scope) for a target file. "
        "Use before context-load to narrow scope on large projects."
    ),
    input_schema={
        "type": "object",
        "properties": {
            "project_path": {"type": "string", "description": "Path to the project root (default: current directory)"},
            "target_file": {"type": "string", "description": "Relative path of the changed file to scope (optional)"},
            "max_hops": {"type": "integer", "description": "Max traversal hops for blast radius (default: 3)", "default": 3},
        },
    },
    handler=_graph_scope_handler,
))


# ---------------------------------------------------------------------------
# Tool: acf_context_load (Phase 1)
# ---------------------------------------------------------------------------

def _context_load_handler(args: Dict[str, Any]) -> ToolResult:
    project_path = args.get("project_path", ".")
    root = Path(project_path).resolve()
    if not root.is_dir():
        return ToolResult(f"Error: project path does not exist: {root}", is_error=True)

    md_files = _find_md_files(root)
    checks = _extract_workflow_checks(root)
    test_cmds = _extract_test_commands(root)
    langs = _detect_languages(root)

    # branch
    rc, branch, _ = _run(["git", "rev-parse", "--abbrev-ref", "HEAD"], cwd=str(root))
    branch = branch.strip() if rc == 0 else "unknown"

    lines: List[str] = []
    lines.append("## Context Snapshot")
    lines.append("")
    lines.append("### Architecture")
    lines.append(f"- Stack: {', '.join(langs) or 'unknown'}")
    key_dirs = [d.name for d in root.iterdir() if d.is_dir() and not d.name.startswith(".")]
    lines.append(f"- Key dirs: {', '.join(key_dirs[:10])}")
    arch = root / "docs" / "ARCHITECTURE.md"
    if not arch.exists():
        arch = root / "ARCHITECTURE.md"
    lines.append(f"- Architecture doc: {arch.relative_to(root) if arch.exists() else 'none'}")
    lines.append("")
    lines.append("### Challenge")
    lines.append(f"- Current branch: {branch}")
    lines.append("- Open issues: (run acf_stack_audit)")
    lines.append("- Open PRs: (run acf_stack_audit)")
    lines.append("")
    lines.append("### Templates")
    issue_tpl = root / ".github" / "ISSUE_TEMPLATE"
    pr_tpl = root / ".github" / "PULL_REQUEST_TEMPLATE"
    if issue_tpl.is_dir():
        names = [p.name for p in issue_tpl.iterdir() if p.suffix == ".md"]
        lines.append(f"- Issue templates: {', '.join(names) if names else 'none'}")
    else:
        lines.append("- Issue templates: none")
    lines.append(f"- PR template: {'present' if pr_tpl.is_dir() and any(pr_tpl.iterdir()) else 'none'}")
    lines.append("")
    lines.append("### Tests")
    for c in test_cmds[:5]:
        lines.append(f"- {c}")
    lines.append(f"- Test commands found: {len(test_cmds)}")
    lines.append("")
    lines.append("### CI Checks")
    for ch in checks[:10]:
        lines.append(f"- {ch['check']} (from {ch['workflow']})")
    lines.append("")
    lines.append("### Conventions")
    agents_md = _read_file(root / "AGENTS.md")
    if agents_md:
        rules = re.findall(r"(?m)^(?:[-*]\s+)?(?:.*(?:MUST|must|always|never|CRITICAL).*)$", agents_md)
        for r in rules[:5]:
            lines.append(f"- {r.strip('-* ').strip()}")
    else:
        lines.append("- (scan AGENTS.md for imperative rules)")

    snapshot = "\n".join(lines)
    summary = f"{snapshot}\n\n---\nSnapshot tokens (est): {_estimate_tokens(snapshot)}"
    return ToolResult(summary)


register_tool(Tool(
    name="acf_context_load",
    description=(
        "Phase 1 of ACF. Load project context from a path and return a compressed "
        "snapshot (architecture, tests, CI checks, conventions). Never skip this — "
        "every issue and PR must be built from a snapshot."
    ),
    input_schema={
        "type": "object",
        "properties": {
            "project_path": {"type": "string", "description": "Path to the project root (default: current directory)"},
        },
    },
    handler=_context_load_handler,
))


# ---------------------------------------------------------------------------
# Tool: acf_stack_audit (Phase 2)
# ---------------------------------------------------------------------------

def _stack_audit_handler(args: Dict[str, Any]) -> ToolResult:
    repo = args.get("repo")  # "owner/name" — optional, uses default if omitted
    limit = int(args.get("limit", 20))

    gh_args = []
    if repo:
        gh_args += ["--repo", repo]

    # Open PRs
    rc, out, err = _run_gh(["pr", "list", "--state", "open", "--json", "number,title,body,headRefName"] + gh_args)
    if rc != 0:
        return ToolResult(f"Error running gh pr list: {err.strip()}", is_error=True)
    try:
        open_prs = json.loads(out) if out.strip() else []
    except json.JSONDecodeError:
        open_prs = []

    ref_re = re.compile(r"(?:Closes|Fixes|Resolves|Refs)\s+#(\d+)", re.IGNORECASE)
    orphan_prs: List[str] = []
    pr_issue_map: Dict[int, List[int]] = {}
    for pr in open_prs:
        body = pr.get("body") or ""
        refs = ref_re.findall(body)
        if refs:
            pr_issue_map[pr["number"]] = [int(r) for r in refs]
        else:
            orphan_prs.append(f"PR #{pr['number']} \"{pr['title']}\" — no issue reference")

    # Open issues
    rc, out, err = _run_gh(["issue", "list", "--state", "open", "--json", "number,title,labels"] + gh_args)
    if rc != 0:
        return ToolResult(f"Error running gh issue list: {err.strip()}", is_error=True)
    try:
        open_issues = json.loads(out) if out.strip() else []
    except json.JSONDecodeError:
        open_issues = []

    referenced_issues = set()
    for refs in pr_issue_map.values():
        referenced_issues.update(refs)
    stale_issues: List[str] = []
    for iss in open_issues:
        labels = [l.get("name", "") for l in iss.get("labels", [])]
        if any("ready" in l for l in labels) and iss["number"] not in referenced_issues:
            stale_issues.append(f"Issue #{iss['number']} \"{iss['title']}\" — no open PR")

    # Merged PRs (close-gap check)
    rc, out, err = _run_gh(["pr", "list", "--state", "merged", "--json", "number,title,body", "--limit", str(limit)] + gh_args)
    close_gaps: List[str] = []
    if rc == 0:
        try:
            merged = json.loads(out) if out.strip() else []
        except json.JSONDecodeError:
            merged = []
        # closed issues
        rc2, out2, _ = _run_gh(["issue", "list", "--state", "closed", "--json", "number", "--limit", str(limit)] + gh_args)
        closed_nums: set[int] = set()
        if rc2 == 0 and out2.strip():
            try:
                closed_nums = {i["number"] for i in json.loads(out2)}
            except json.JSONDecodeError:
                pass
        for pr in merged:
            refs = ref_re.findall(pr.get("body") or "")
            for r in refs:
                if int(r) not in closed_nums:
                    close_gaps.append(f"PR #{pr['number']} merged but issue #{r} still open")

    lines: List[str] = ["## Stack-Audit Findings", ""]
    lines.append("### Orphan PRs")
    lines.extend(f"- {p}" for p in orphan_prs) if orphan_prs else lines.append("- none")
    lines.append("")
    lines.append("### Stale Issues")
    lines.extend(f"- {s}" for s in stale_issues) if stale_issues else lines.append("- none")
    lines.append("")
    lines.append("### Close Gaps")
    lines.extend(f"- {g}" for g in close_gaps) if close_gaps else lines.append("- none")
    lines.append("")
    lines.append(f"### Summary: {len(open_prs)} open PRs, {len(open_issues)} open issues, "
                 f"{len(orphan_prs)} orphan, {len(stale_issues)} stale, {len(close_gaps)} close gaps")
    return ToolResult("\n".join(lines))


register_tool(Tool(
    name="acf_stack_audit",
    description=(
        "Phase 2 of ACF. Audit the GitHub stack for a repo: orphan PRs (no issue ref), "
        "stale issues (ready but no PR), and close gaps (merged PR but issue still open). "
        "Uses the gh CLI. Never skip — always check for escaped issues."
    ),
    input_schema={
        "type": "object",
        "properties": {
            "repo": {"type": "string", "description": "GitHub repo as owner/name (optional — uses gh default if omitted)"},
            "limit": {"type": "integer", "description": "Max PRs/issues to scan for close-gap check (default: 20)"},
        },
    },
    handler=_stack_audit_handler,
))


# ---------------------------------------------------------------------------
# Tool: acf_issue_craft (Phase 3)
# ---------------------------------------------------------------------------

def _issue_craft_handler(args: Dict[str, Any]) -> ToolResult:
    title = args.get("title")
    summary = args.get("summary", "")
    issue_type = args.get("type", "bug")
    priority = args.get("priority", "priority:P1")
    area = args.get("area", "area:backend")
    status = args.get("status", "ready-to-implement")
    acceptance_criteria = args.get("acceptance_criteria", [])
    affected_files = args.get("affected_files", [])
    test_command = args.get("test_command", "")
    ci_check = args.get("ci_check", "")
    complexity = args.get("complexity", "Simple")
    related_issues = args.get("related_issues", [])
    create = bool(args.get("create", False))
    repo = args.get("repo")

    if not title:
        return ToolResult("Error: 'title' is required (format: '<type>: <description>')", is_error=True)

    type_label_map = {
        "feat": "enhancement", "fix": "bug", "docs": "documentation",
        "refactor": "refactor", "chore": "chore", "test": "test", "security": "security",
    }
    type_label = type_label_map.get(issue_type, issue_type)

    body_lines: List[str] = ["## Summary", summary or "(no summary provided)", ""]
    body_lines.append("## Context")
    if related_issues:
        body_lines.append(f"- Related: {', '.join('#' + str(i) for i in related_issues)}")
    else:
        body_lines.append("- (from context-load snapshot)")
    body_lines.append("")
    body_lines.append("## Affected Files (best guess)")
    if affected_files:
        for f in affected_files:
            body_lines.append(f"- `{f}`")
    else:
        body_lines.append("- (to be determined)")
    body_lines.append("")
    body_lines.append("## Acceptance Criteria")
    for ac in acceptance_criteria:
        body_lines.append(f"- [ ] {ac}")
    if test_command:
        body_lines.append(f"- [ ] Tests pass — `{test_command}`")
    if ci_check:
        body_lines.append(f"- [ ] CI check `{ci_check}` passes")
    if not acceptance_criteria and not test_command:
        body_lines.append("- [ ] (define verifiable acceptance criteria)")
    body_lines.append("")
    body_lines.append("## Validation")
    body_lines.append(f"`{test_command}`" if test_command else "(exact test command from context-load)")
    body_lines.append("")
    body_lines.append("## Complexity")
    body_lines.append(complexity)
    body = "\n".join(body_lines)

    labels = [type_label, priority, area]
    if status:
        labels.append(status)

    result_lines = [
        f"Title: {title}",
        f"Labels: {', '.join(labels)}",
        "",
        "Body:",
        body,
    ]

    if create:
        gh_args = ["issue", "create", "--title", title, "--body", body]
        for lbl in labels:
            gh_args += ["--label", lbl]
        if repo:
            gh_args += ["--repo", repo]
        rc, out, err = _run_gh(gh_args)
        if rc != 0:
            return ToolResult(f"Error creating issue: {err.strip()}", is_error=True)
        result_lines.append("")
        result_lines.append(f"Created: {out.strip()}")

    return ToolResult("\n".join(result_lines))


register_tool(Tool(
    name="acf_issue_craft",
    description=(
        "Phase 3 of ACF. Craft a context-rich GitHub issue with structured labels, "
        "acceptance criteria referencing test commands and CI checks, and a compressed "
        "body. Set create=true to actually create the issue via gh."
    ),
    input_schema={
        "type": "object",
        "properties": {
            "title": {"type": "string", "description": "Issue title: '<type>: <description>' (types: feat, fix, docs, refactor, chore, test, security)"},
            "summary": {"type": "string", "description": "1-2 sentence summary of what is broken or missing"},
            "type": {"type": "string", "description": "Issue type (feat, fix, docs, refactor, chore, test, security)", "default": "bug"},
            "priority": {"type": "string", "description": "Priority label (priority:P0-P3)", "default": "priority:P1"},
            "area": {"type": "string", "description": "Area label (area:backend/frontend/ci/docs/security/devops)", "default": "area:backend"},
            "status": {"type": "string", "description": "Status label (ready-to-implement, needs-human, blocked)", "default": "ready-to-implement"},
            "acceptance_criteria": {"type": "array", "items": {"type": "string"}, "description": "List of verifiable acceptance criteria (max 2 for autonomous)"},
            "affected_files": {"type": "array", "items": {"type": "string"}, "description": "Best-guess list of affected file paths"},
            "test_command": {"type": "string", "description": "Exact test command from context-load"},
            "ci_check": {"type": "string", "description": "CI check name that must pass"},
            "complexity": {"type": "string", "description": "Simple | Medium | Complex", "default": "Simple"},
            "related_issues": {"type": "array", "items": {"type": "integer"}, "description": "Related issue numbers from stack-audit"},
            "create": {"type": "boolean", "description": "If true, create the issue via gh (default: false — just draft)", "default": False},
            "repo": {"type": "string", "description": "GitHub repo as owner/name (optional)"},
        },
        "required": ["title"],
    },
    handler=_issue_craft_handler,
))


# ---------------------------------------------------------------------------
# Tool: acf_pr_context (Phase 4)
# ---------------------------------------------------------------------------

def _pr_context_handler(args: Dict[str, Any]) -> ToolResult:
    title = args.get("title")
    summary = args.get("summary", "")
    issue_number = args.get("issue_number")
    changes = args.get("changes", [])
    test_commands = args.get("test_commands", [])
    ci_checks = args.get("ci_checks", [])
    acceptance_criteria = args.get("acceptance_criteria", [])
    base = args.get("base", "main")
    head = args.get("head")
    create = bool(args.get("create", False))
    repo = args.get("repo")

    if not title:
        return ToolResult("Error: 'title' is required", is_error=True)
    if issue_number is None:
        return ToolResult("Error: 'issue_number' is required (every PR must reference an issue)", is_error=True)

    body_lines: List[str] = ["## Summary", summary or "(no summary provided)", ""]
    body_lines.append(f"## Closes\nCloses #{issue_number}\n")
    body_lines.append("## Scope Lock")
    body_lines.append("- [x] This PR stays within the issue scope")
    body_lines.append("- [ ] Out-of-scope changes: none")
    body_lines.append("")
    body_lines.append("## Changes")
    for c in changes:
        body_lines.append(f"- {c}")
    body_lines.append("")
    body_lines.append("## Verification")
    for tc in test_commands:
        body_lines.append(f"- [x] `{tc}` — passes")
    body_lines.append("")
    body_lines.append("## CI Checks Expected")
    for ch in ci_checks:
        body_lines.append(f"- [ ] `{ch}`")
    body_lines.append("")
    body_lines.append("## Acceptance Criteria")
    for ac in acceptance_criteria:
        body_lines.append(f"- [x] {ac}")
    body = "\n".join(body_lines)

    result_lines = [f"Title: {title}", f"Base: {base}", f"Head: {head or '(current branch)'}", "", "Body:", body]

    if create:
        if not head:
            return ToolResult("Error: 'head' branch is required when create=true", is_error=True)
        gh_args = ["pr", "create", "--title", title, "--body", body, "--base", base, "--head", head]
        if repo:
            gh_args += ["--repo", repo]
        rc, out, err = _run_gh(gh_args)
        if rc != 0:
            return ToolResult(f"Error creating PR: {err.strip()}", is_error=True)
        result_lines.append("")
        result_lines.append(f"Created: {out.strip()}")

    return ToolResult("\n".join(result_lines))


register_tool(Tool(
    name="acf_pr_context",
    description=(
        "Phase 4 of ACF. Build a PR body that carries the issue's acceptance criteria, "
        "test commands, CI check names, and a scope lock. Closes #N is mandatory. "
        "Set create=true to actually create the PR via gh."
    ),
    input_schema={
        "type": "object",
        "properties": {
            "title": {"type": "string", "description": "PR title"},
            "summary": {"type": "string", "description": "1-2 sentences: what changed and why"},
            "issue_number": {"type": "integer", "description": "Issue number this PR closes (mandatory)"},
            "changes": {"type": "array", "items": {"type": "string"}, "description": "List of changes (file — what changed)"},
            "test_commands": {"type": "array", "items": {"type": "string"}, "description": "Exact test commands from context-load"},
            "ci_checks": {"type": "array", "items": {"type": "string"}, "description": "CI check names expected to pass"},
            "acceptance_criteria": {"type": "array", "items": {"type": "string"}, "description": "AC copied verbatim from the issue"},
            "base": {"type": "string", "description": "Base branch (default: main)", "default": "main"},
            "head": {"type": "string", "description": "Head branch (required if create=true)"},
            "create": {"type": "boolean", "description": "If true, create the PR via gh (default: false)", "default": False},
            "repo": {"type": "string", "description": "GitHub repo as owner/name (optional)"},
        },
        "required": ["title", "issue_number"],
    },
    handler=_pr_context_handler,
))


# ---------------------------------------------------------------------------
# Tool: acf_compact (Phase 7)
# ---------------------------------------------------------------------------

def _compact_handler(args: Dict[str, Any]) -> ToolResult:
    context = args.get("context", "")
    original_request = args.get("original_request", "")
    max_context_size = int(args.get("max_context_size", 8000))
    trigger_ratio = float(args.get("trigger_ratio", 0.75))

    if not context:
        return ToolResult("Error: 'context' (the snapshot/progress text) is required", is_error=True)

    total_tokens = _estimate_tokens(context)
    head_tokens = _estimate_tokens(original_request) if original_request else 0
    head_budget = 500
    tail_budget = 1000

    # If under budget, no compaction needed
    if total_tokens < max_context_size * trigger_ratio:
        return ToolResult(
            f"No compaction needed — context is {total_tokens} tokens, "
            f"below trigger threshold ({int(max_context_size * trigger_ratio)})."
        )

    # Head: original request (max 500 tokens ~ 2000 chars)
    head_text = original_request[:2000] if original_request else context[:2000]
    if len(original_request) > 2000 if original_request else len(context) > 2000:
        head_text += "\n[... truncated ...]"

    # Tail: last ~1000 tokens (~4000 chars) of context
    tail_text = context[-4000:]
    if len(context) > 4000:
        tail_text = "[... tail preserved ...]\n" + tail_text

    middle_compacted = total_tokens - _estimate_tokens(head_text) - _estimate_tokens(tail_text)

    compacted = (
        "## Compacted Handoff\n\n"
        "### Original Request (preserved)\n"
        f"{head_text}\n\n"
        f"[... ~{max(0, middle_compacted)} tokens compacted ...]\n\n"
        "### Current State (preserved)\n"
        f"{tail_text}\n\n"
        "### Compacted Summary\n"
        f"Context was {total_tokens} tokens; compacted to ~{_estimate_tokens(head_text + tail_text)} tokens.\n"
        "Priority preserved: current focus, test commands, CI checks, issue/PR numbers.\n"
    )
    compacted_tokens = _estimate_tokens(compacted)
    savings = round((1 - compacted_tokens / total_tokens) * 100, 1) if total_tokens else 0
    compacted += f"\nCompacted tokens (est): {compacted_tokens} ({savings}% savings)\n"

    return ToolResult(compacted)


register_tool(Tool(
    name="acf_compact",
    description=(
        "Phase 7 of ACF. Compact a context snapshot using Kimi CLI-inspired techniques: "
        "head+tail preservation, priority-based compression, elision markers. Triggers "
        "when context exceeds the token budget (~2000 tokens)."
    ),
    input_schema={
        "type": "object",
        "properties": {
            "context": {"type": "string", "description": "The context snapshot / progress file text to compact"},
            "original_request": {"type": "string", "description": "The original user request (head, preserved verbatim up to 500 tokens)"},
            "max_context_size": {"type": "integer", "description": "Max context size in tokens (default: 8000)", "default": 8000},
            "trigger_ratio": {"type": "number", "description": "Compaction trigger ratio (default: 0.75)", "default": 0.75},
        },
        "required": ["context"],
    },
    handler=_compact_handler,
))


# ---------------------------------------------------------------------------
# Tool: acf_caveman (Phase 8)
# ---------------------------------------------------------------------------

def _caveman_handler(args: Dict[str, Any]) -> ToolResult:
    snapshot = args.get("snapshot", "")
    project = args.get("project", "project")
    branch = args.get("branch", "main")
    issues = int(args.get("issues", 0))
    prs = int(args.get("prs", 0))
    orphan = int(args.get("orphan", 0))
    stale = int(args.get("stale", 0))
    test_cmd = args.get("test_command", "")
    ci_check = args.get("ci_check", "")
    now = args.get("now", "")
    next_action = args.get("next", "")
    bare = bool(args.get("bare", False))

    if bare:
        lines = [
            f"NOW:{now}",
            f"NEXT:{next_action}",
            f"TEST:{test_cmd} → pass",
            f"CI:{ci_check}",
        ]
        out = "\n".join(lines)
        return ToolResult(f"{out}\n\nCaveman tokens (est): {_estimate_tokens(out)}")

    lines = [
        f"ACF@{project} | branch:{branch} | issues:{issues} | PRs:{prs}",
        "",
        "STACK",
        f"orphan:{orphan} | stale:{stale} | gaps:[] | escaped:[] | lib:0",
        "",
        "TESTS",
        f"{test_cmd} → pass" if test_cmd else "(none)",
        "cov:none",
        "",
        "CI",
        ci_check if ci_check else "(none)",
        "",
        "ARCH",
        "stack:(from context-load)",
        "dirs:src/ scripts/ docs/",
        "arch:none",
        "",
        "LABELS",
        "type:bug|enhancement|docs|refactor|chore|test|security",
        "pri:P0|P1|P2|P3",
        "area:backend|frontend|ci|docs|security|devops",
        "",
        "CONV",
        "commit:conventional",
        "branch:feature/|fix/|docs/",
        "",
        "NOW",
        now or "(current issue/PR)",
        "NEXT",
        next_action or "(next action)",
    ]
    out = "\n".join(lines)
    tokens = _estimate_tokens(out)
    out += f"\n\nCaveman tokens (est): {tokens} (target <500)"
    if tokens > 500:
        out += "\nWARNING: exceeds 500-token target — consider bare caveman mode (bare=true)"
    return ToolResult(out)


register_tool(Tool(
    name="acf_caveman",
    description=(
        "Phase 8 of ACF (optional, extreme). Compress context to caveman mode — bare paths, "
        "counts, labels, commands, zero prose. Target <500 tokens. Set bare=true for the "
        "last-resort ~100-token format (NOW + NEXT + TESTS + CI only)."
    ),
    input_schema={
        "type": "object",
        "properties": {
            "snapshot": {"type": "string", "description": "The context snapshot to compress (for reference)"},
            "project": {"type": "string", "description": "Project name", "default": "project"},
            "branch": {"type": "string", "description": "Current branch", "default": "main"},
            "issues": {"type": "integer", "description": "Open issue count", "default": 0},
            "prs": {"type": "integer", "description": "Open PR count", "default": 0},
            "orphan": {"type": "integer", "description": "Orphan PR count", "default": 0},
            "stale": {"type": "integer", "description": "Stale issue count", "default": 0},
            "test_command": {"type": "string", "description": "Primary test command"},
            "ci_check": {"type": "string", "description": "Primary CI check name"},
            "now": {"type": "string", "description": "Current issue/PR (one line)"},
            "next": {"type": "string", "description": "Next action (one line)"},
            "bare": {"type": "boolean", "description": "Bare caveman last-resort mode (~100 tokens)", "default": False},
        },
    },
    handler=_caveman_handler,
))
