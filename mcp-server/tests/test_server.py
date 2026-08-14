"""Tests for the MCP server core: protocol, registry, dispatch."""

import json

import pytest

from acf_mcp import server
from acf_mcp.server import (
    PROTOCOL_VERSION,
    SERVER_NAME,
    handle_request,
    _make_response,
    _make_error,
)


# Ensure tools are registered for tools/list tests
def setup_module(module):
    from acf_mcp import tools  # noqa: F401 — side effect: registers tools


# ---------------------------------------------------------------------------
# JSON-RPC helpers
# ---------------------------------------------------------------------------

def test_make_response_shape():
    resp = _make_response(1, {"ok": True})
    assert resp["jsonrpc"] == "2.0"
    assert resp["id"] == 1
    assert resp["result"] == {"ok": True}
    assert "error" not in resp


def test_make_error_shape():
    resp = _make_error(2, -32601, "not found")
    assert resp["jsonrpc"] == "2.0"
    assert resp["id"] == 2
    assert resp["error"]["code"] == -32601
    assert resp["error"]["message"] == "not found"
    assert "result" not in resp


# ---------------------------------------------------------------------------
# initialize
# ---------------------------------------------------------------------------

def test_initialize_returns_server_info():
    resp = handle_request({"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {}})
    assert resp is not None
    assert resp["id"] == 1
    result = resp["result"]
    assert result["protocolVersion"] == PROTOCOL_VERSION
    assert result["serverInfo"]["name"] == SERVER_NAME
    assert "tools" in result["capabilities"]


def test_initialized_notification_returns_none():
    resp = handle_request({"jsonrpc": "2.0", "method": "notifications/initialized"})
    assert resp is None


# ---------------------------------------------------------------------------
# tools/list
# ---------------------------------------------------------------------------

def test_tools_list_returns_all_seven_tools():
    resp = handle_request({"jsonrpc": "2.0", "id": 2, "method": "tools/list", "params": {}})
    assert resp is not None
    names = {t["name"] for t in resp["result"]["tools"]}
    expected = {
        "acf_graph_scope",
        "acf_context_load",
        "acf_stack_audit",
        "acf_issue_craft",
        "acf_pr_context",
        "acf_compact",
        "acf_caveman",
    }
    assert expected.issubset(names), f"missing tools: {expected - names}"


def test_each_tool_has_input_schema():
    resp = handle_request({"jsonrpc": "2.0", "id": 3, "method": "tools/list", "params": {}})
    for t in resp["result"]["tools"]:
        assert "inputSchema" in t
        assert t["inputSchema"]["type"] == "object"
        assert "properties" in t["inputSchema"]


# ---------------------------------------------------------------------------
# tools/call
# ---------------------------------------------------------------------------

def test_call_unknown_tool_returns_error():
    resp = handle_request({
        "jsonrpc": "2.0", "id": 4, "method": "tools/call",
        "params": {"name": "does_not_exist", "arguments": {}},
    })
    assert "error" in resp
    assert resp["error"]["code"] == -32602  # INVALID_PARAMS via ValueError


def test_call_missing_name_returns_error():
    resp = handle_request({
        "jsonrpc": "2.0", "id": 5, "method": "tools/call", "params": {"arguments": {}},
    })
    assert "error" in resp


def test_call_missing_method_returns_error():
    resp = handle_request({"jsonrpc": "2.0", "id": 6})
    assert "error" in resp
    assert resp["error"]["code"] == -32600  # INVALID_REQUEST


def test_method_not_found():
    resp = handle_request({"jsonrpc": "2.0", "id": 7, "method": "no/such/method"})
    assert "error" in resp
    assert resp["error"]["code"] == -32601  # METHOD_NOT_FOUND


# ---------------------------------------------------------------------------
# ToolResult rendering
# ---------------------------------------------------------------------------

def test_tool_result_to_mcp():
    from acf_mcp.server import ToolResult
    r = ToolResult("hello")
    mcp = r.to_mcp()
    assert mcp["content"][0]["type"] == "text"
    assert mcp["content"][0]["text"] == "hello"
    assert mcp["isError"] is False


def test_tool_result_error_flag():
    from acf_mcp.server import ToolResult
    r = ToolResult("boom", is_error=True)
    assert r.to_mcp()["isError"] is True
