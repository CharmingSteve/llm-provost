#!/usr/bin/env python3

import importlib.util
import pathlib
import sys


def replace_once(path: pathlib.Path, old: str, new: str) -> None:
    source = path.read_text(encoding="utf-8")
    if old not in source:
        raise SystemExit(f"{path}: expected compatibility target was not found")
    if source.count(old) != 1:
        raise SystemExit(f"{path}: expected one compatibility target, found {source.count(old)}")
    path.write_text(source.replace(old, new), encoding="utf-8")
    pathlib.Path(importlib.util.cache_from_source(str(path))).unlink(missing_ok=True)


def main() -> None:
    if len(sys.argv) != 2:
        raise SystemExit("usage: patch_alpaca_fastmcp.py SITE_PACKAGES")

    package = pathlib.Path(sys.argv[1]) / "alpaca_mcp_server"
    security = package / "security.py"
    server = package / "server.py"

    replace_once(
        security,
        "from fastmcp.tools.tool import ToolResult",
        "from fastmcp.tools.base import ToolResult",
    )
    replace_once(
        server,
        '''def _get_trading_base_url() -> str:
    paper = os.environ.get("ALPACA_PAPER_TRADE", "true").lower() in ("true", "1", "yes")
    return TRADING_API_BASE_URLS["paper" if paper else "live"]
''',
        '''def _get_trading_base_url() -> str:
    forced = os.environ.get("TRADE_API_URL")
    if forced:
        return forced.rstrip("/")
    paper = os.environ.get("ALPACA_PAPER_TRADE", "true").lower() in ("true", "1", "yes")
    return TRADING_API_BASE_URLS["paper" if paper else "live"]
''',
    )


if __name__ == "__main__":
    main()
