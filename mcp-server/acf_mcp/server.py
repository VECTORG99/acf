"""MCP server core: JSON-RPC 2.0 over stdio implementing the Model Context Protocol.

This is a minimal, dependency-free implementation of the MCP protocol
(https://modelcontextprotocol.io) using stdio transport. It supports:

  * initialize / initialized handshake
  * tools/list — enumerate registered tools
  * tools/call — invoke a tool by name with JSON arguments

No external packages are required — only the Python standard library.
"""

from __future__ import annotations

import json
import sys
import traceback
from typing import Any, Callable, Dict, List, Optional


# ---------------------------------------------------------------------------
# Tool registry
# ---------------------------------------------------------------------------

class Tool:
    """A single MCP tool: name, description, JSON-schema input, and handler."""

    def __init__(
        self,
        name: str,
        description: str,
        input_schema: Dict[str, Any],
        handler: Callable[[Dict[str, Any]], "ToolResult"],
    ) -> None:
        self.name = name
        self.description = description
        self.input_schema = input_schema
        self.handler = handler

    def to_dict(self) -> Dict[str, Any]:
        return {
            "name": self.name,
            "description": self.description,
            "inputSchema": self.input_schema,
        }


class ToolResult:
    """Result of a tool call, rendered as MCP content blocks."""

    def __init__(self, text: str, is_error: bool = False) -> None:
        self.text = text
        self.is_error = is_error

    def to_mcp(self) -> Dict[str, Any]:
        return {
            "content": [{"type": "text", "text": self.text}],
            "isError": self.is_error,
        }


# Global registry — populated by the tools module.
_TOOLS: Dict[str, Tool] = {}


def register_tool(tool: Tool) -> None:
    _TOOLS[tool.name] = tool


def list_tools() -> List[Tool]:
    return list(_TOOLS.values())


def get_tool(name: str) -> Optional[Tool]:
    return _TOOLS.get(name)


# ---------------------------------------------------------------------------
# JSON-RPC 2.0 helpers
# ---------------------------------------------------------------------------

PROTOCOL_VERSION = "2024-11-05"
SERVER_NAME = "acf-mcp"
SERVER_VERSION = "0.1.0"


def _make_response(req_id: Any, result: Any) -> Dict[str, Any]:
    return {"jsonrpc": "2.0", "id": req_id, "result": result}


def _make_error(req_id: Any, code: int, message: str, data: Any = None) -> Dict[str, Any]:
    err = {"code": code, "message": message}
    if data is not None:
        err["data"] = data
    return {"jsonrpc": "2.0", "id": req_id, "error": err}


# JSON-RPC error codes
PARSE_ERROR = -32700
INVALID_REQUEST = -32600
METHOD_NOT_FOUND = -32601
INVALID_PARAMS = -32602
INTERNAL_ERROR = -32603


# ---------------------------------------------------------------------------
# Method dispatch
# ---------------------------------------------------------------------------

def _handle_initialize(params: Dict[str, Any]) -> Dict[str, Any]:
    return {
        "protocolVersion": PROTOCOL_VERSION,
        "capabilities": {"tools": {}},
        "serverInfo": {
            "name": SERVER_NAME,
            "version": SERVER_VERSION,
        },
    }


def _handle_tools_list(_params: Dict[str, Any]) -> Dict[str, Any]:
    return {"tools": [t.to_dict() for t in list_tools()]}


def _handle_tools_call(params: Dict[str, Any]) -> Dict[str, Any]:
    name = params.get("name")
    if not name:
        raise ValueError("Missing required parameter: name")
    arguments = params.get("arguments", {}) or {}
    tool = get_tool(name)
    if tool is None:
        raise ValueError(f"Unknown tool: {name}")
    result = tool.handler(arguments)
    return result.to_mcp()


_METHODS: Dict[str, Callable[[Dict[str, Any]], Any]] = {
    "initialize": _handle_initialize,
    "tools/list": _handle_tools_list,
    "tools/call": _handle_tools_call,
}


def handle_request(req: Dict[str, Any]) -> Optional[Dict[str, Any]]:
    """Process a single JSON-RPC request object. Returns a response or None."""
    req_id = req.get("id")
    method = req.get("method")
    params = req.get("params") or {}

    if method is None:
        return _make_error(req_id, INVALID_REQUEST, "Missing method")

    # notifications (no id) get no response
    if req_id is None and method in ("notifications/initialized",):
        return None

    handler = _METHODS.get(method)
    if handler is None:
        return _make_error(req_id, METHOD_NOT_FOUND, f"Method not found: {method}")

    try:
        result = handler(params)
        return _make_response(req_id, result)
    except ValueError as exc:
        return _make_error(req_id, INVALID_PARAMS, str(exc))
    except Exception as exc:  # noqa: BLE001 — surface every error to the client
        tb = traceback.format_exc()
        return _make_error(req_id, INTERNAL_ERROR, str(exc), {"traceback": tb})


# ---------------------------------------------------------------------------
# stdio transport loop
# ---------------------------------------------------------------------------

def _read_line() -> Optional[Dict[str, Any]]:
    line = sys.stdin.readline()
    if not line:
        return None
    line = line.strip()
    if not line:
        return None
    try:
        return json.loads(line)
    except json.JSONDecodeError as exc:
        # Send a parse-level error (id null per spec)
        sys.stderr.write(f"JSON parse error: {exc}\n")
        return None


def _write_message(msg: Dict[str, Any]) -> None:
    data = json.dumps(msg)
    sys.stdout.write(data + "\n")
    sys.stdout.flush()


def serve() -> None:
    """Main stdio loop: read JSON-RPC messages, dispatch, write responses."""
    while True:
        req = _read_line()
        if req is None:
            # EOF or blank line on a clean stream — keep waiting unless stdin closed
            if sys.stdin.closed:
                break
            continue
        if not isinstance(req, dict):
            _write_message(_make_error(None, INVALID_REQUEST, "Request must be a JSON object"))
            continue
        resp = handle_request(req)
        if resp is not None:
            _write_message(resp)


def main() -> None:
    """Entry point for the `acf-mcp` console script."""
    # Importing tools registers them via the decorators/registration calls.
    from . import tools  # noqa: F401 — side effect: registers all tools
    serve()


if __name__ == "__main__":
    main()
