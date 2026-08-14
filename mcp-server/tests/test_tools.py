"""Tests for the ACF tool implementations (no network, no gh required)."""

import os
import tempfile
from pathlib import Path

import pytest

from acf_mcp import tools
from acf_mcp.tools import (
    _estimate_tokens,
    _detect_languages,
    _build_dependency_graph,
    _blast_radius,
    _context_scope,
    _graph_scope_handler,
    _context_load_handler,
    _issue_craft_handler,
    _pr_context_handler,
    _compact_handler,
    _caveman_handler,
)
from acf_mcp.server import ToolResult


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

def _make_project() -> tempfile.TemporaryDirectory:
    d = tempfile.TemporaryDirectory()
    root = Path(d.name)
    (root / "README.md").write_text(
        "# TestProj\n\nRun tests with `bash scripts/test.sh`.\n"
    )
    (root / "AGENTS.md").write_text(
        "# Agents\n\n- MUST use conventional commits\n- never skip tests\n"
    )
    (root / "docs").mkdir()
    (root / "docs" / "ARCHITECTURE.md").write_text("# Architecture\n\nLayered.\n")
    (root / "scripts").mkdir()
    (root / "scripts" / "test.sh").write_text("#!/bin/bash\necho ok\n")
    (root / "src").mkdir()
    (root / "src" / "main.py").write_text("import os\nfrom src.utils import helper\n")
    (root / "src" / "utils.py").write_text("def helper():\n    return 1\n")
    (root / ".github" / "workflows").mkdir(parents=True)
    (root / ".github" / "workflows" / "ci.yml").write_text(
        "name: CI\non: [push]\njobs:\n  test:\n    runs-on: ubuntu-latest\n  lint:\n    runs-on: ubuntu-latest\n"
    )
    return d


# ---------------------------------------------------------------------------
# estimate_tokens
# ---------------------------------------------------------------------------

def test_estimate_tokens_positive():
    assert _estimate_tokens("hello world") >= 1


def test_estimate_tokens_empty():
    assert _estimate_tokens("") == 1


# ---------------------------------------------------------------------------
# detect_languages
# ---------------------------------------------------------------------------

def test_detect_languages_finds_python():
    with _make_project() as d:
        langs = _detect_languages(Path(d))
        assert "python" in langs


# ---------------------------------------------------------------------------
# dependency graph
# ---------------------------------------------------------------------------

def test_build_dependency_graph_has_nodes():
    with _make_project() as d:
        graph = _build_dependency_graph(Path(d))
        assert graph["node_count"] >= 2
        assert "languages" in graph
        assert isinstance(graph["nodes"], dict)


def test_blast_radius_and_context_scope():
    with _make_project() as d:
        graph = _build_dependency_graph(Path(d))
        # utils.py is imported by main.py, so main.py depends on utils
        # blast radius of utils.py should include main.py
        blast = _blast_radius(graph, "src/utils.py")
        assert isinstance(blast, list)
        # context scope of main.py should include utils.py
        scope = _context_scope(graph, "src/main.py")
        assert isinstance(scope, list)


# ---------------------------------------------------------------------------
# graph_scope tool
# ---------------------------------------------------------------------------

def test_graph_scope_handler_returns_markdown():
    with _make_project() as d:
        result = _graph_scope_handler({"project_path": d})
        assert isinstance(result, ToolResult)
        assert "Dependency Graph" in result.text
        assert "Nodes:" in result.text


def test_graph_scope_handler_invalid_path():
    result = _graph_scope_handler({"project_path": "/no/such/path/xyz"})
    assert result.is_error is True


def test_graph_scope_with_target():
    with _make_project() as d:
        result = _graph_scope_handler({"project_path": d, "target_file": "src/main.py"})
        assert "Scope for:" in result.text
        assert "reduction" in result.text


# ---------------------------------------------------------------------------
# context_load tool
# ---------------------------------------------------------------------------

def test_context_load_handler_returns_snapshot():
    with _make_project() as d:
        result = _context_load_handler({"project_path": d})
        assert "Context Snapshot" in result.text
        assert "Architecture" in result.text
        assert "CI Checks" in result.text
        assert "Snapshot tokens" in result.text


def test_context_load_invalid_path():
    result = _context_load_handler({"project_path": "/no/such/xyz"})
    assert result.is_error is True


def test_context_load_extracts_ci_checks():
    with _make_project() as d:
        result = _context_load_handler({"project_path": d})
        assert "test" in result.text and "ci.yml" in result.text


# ---------------------------------------------------------------------------
# issue_craft tool
# ---------------------------------------------------------------------------

def test_issue_craft_requires_title():
    result = _issue_craft_handler({})
    assert result.is_error is True
    assert "title" in result.text


def test_issue_craft_draft_body():
    result = _issue_craft_handler({
        "title": "fix: flashlight uses wrong method",
        "summary": "Flashlight calls :Fire() instead of :FireServer().",
        "type": "fix",
        "acceptance_criteria": ["Flashlight uses :FireServer()", "Regression test added"],
        "test_command": "bash scripts/test.sh",
        "ci_check": "test",
    })
    assert result.is_error is False
    assert "Title: fix: flashlight uses wrong method" in result.text
    assert "Closes" not in result.text  # issue body, not PR
    assert "## Acceptance Criteria" in result.text
    assert "Flashlight uses :FireServer()" in result.text
    assert "bug" in result.text  # type label mapped from fix


def test_issue_craft_labels_include_type_priority_area():
    result = _issue_craft_handler({"title": "feat: add thing", "type": "feat"})
    assert "enhancement" in result.text  # feat -> enhancement
    assert "priority:P1" in result.text
    assert "area:backend" in result.text


# ---------------------------------------------------------------------------
# pr_context tool
# ---------------------------------------------------------------------------

def test_pr_context_requires_title():
    result = _pr_context_handler({"issue_number": 1})
    assert result.is_error is True


def test_pr_context_requires_issue_number():
    result = _pr_context_handler({"title": "fix: thing"})
    assert result.is_error is True
    assert "issue_number" in result.text


def test_pr_context_body_has_closes():
    result = _pr_context_handler({
        "title": "fix: thing",
        "issue_number": 42,
        "summary": "Fixes the thing.",
        "changes": ["src/a.py — changed x"],
        "test_commands": ["bash scripts/test.sh"],
        "ci_checks": ["test"],
        "acceptance_criteria": ["Thing is fixed"],
    })
    assert "Closes #42" in result.text
    assert "## Scope Lock" in result.text
    assert "## Acceptance Criteria" in result.text


def test_pr_context_create_requires_head():
    result = _pr_context_handler({
        "title": "fix: thing",
        "issue_number": 1,
        "create": True,
    })
    assert result.is_error is True
    assert "head" in result.text


# ---------------------------------------------------------------------------
# compact tool
# ---------------------------------------------------------------------------

def test_compact_no_compaction_needed_when_small():
    result = _compact_handler({"context": "tiny context", "max_context_size": 8000})
    assert "No compaction needed" in result.text


def test_compact_compacts_large_context():
    big = "word " * 5000  # ~25000 chars ~ 6000+ tokens
    result = _compact_handler({
        "context": big,
        "original_request": "fix the bug",
        "max_context_size": 1000,
        "trigger_ratio": 0.5,
    })
    assert "Compacted Handoff" in result.text
    assert "Original Request" in result.text
    assert "tokens compacted" in result.text
    assert "savings" in result.text


def test_compact_requires_context():
    result = _compact_handler({})
    assert result.is_error is True


# ---------------------------------------------------------------------------
# caveman tool
# ---------------------------------------------------------------------------

def test_caveman_basic_under_500_tokens():
    result = _caveman_handler({
        "project": "testproj",
        "branch": "fix/thing",
        "issues": 3,
        "prs": 1,
        "orphan": 1,
        "stale": 2,
        "test_command": "bash scripts/test.sh",
        "ci_check": "test",
        "now": "fixing flashlight",
        "next": "create issue",
    })
    assert "ACF@testproj" in result.text
    assert "Caveman tokens" in result.text
    # extract token count
    import re
    m = re.search(r"Caveman tokens \(est\): (\d+)", result.text)
    assert m is not None
    assert int(m.group(1)) < 500


def test_caveman_bare_mode():
    result = _caveman_handler({
        "now": "fixing thing",
        "next": "open PR",
        "test_command": "pytest",
        "ci_check": "test",
        "bare": True,
    })
    assert result.text.startswith("NOW:fixing thing")
    assert "NEXT:open PR" in result.text
    assert "TEST:pytest" in result.text
    assert "CI:test" in result.text


def test_caveman_bare_is_smaller_than_full():
    full = _caveman_handler({"now": "x", "next": "y", "test_command": "t", "ci_check": "c"})
    bare = _caveman_handler({"now": "x", "next": "y", "test_command": "t", "ci_check": "c", "bare": True})
    import re
    fm = re.search(r"Caveman tokens \(est\): (\d+)", full.text)
    bm = re.search(r"Caveman tokens \(est\): (\d+)", bare.text)
    assert int(bm.group(1)) < int(fm.group(1))
