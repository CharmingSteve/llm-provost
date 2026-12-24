#!/bin/sh
# Exit immediately if any command fails.
set -e

# Load secrets from mounted files (set by bootstrap or docker compose).
# Each secret is optional, and is only exported if its file is present.
if [ -f /run/secrets/alpaca_api_key ]; then
  # Read Alpaca API key from the Docker/K8s secrets mount.
  ALPACA_API_KEY="$(cat /run/secrets/alpaca_api_key)"
  # Export so child processes (the MCP server) can read it.
  export ALPACA_API_KEY
fi
if [ -f /run/secrets/alpaca_secret_key ]; then
  # Read Alpaca secret key from the Docker/K8s secrets mount.
  ALPACA_SECRET_KEY="$(cat /run/secrets/alpaca_secret_key)"
  # Export so child processes (the MCP server) can read it.
  export ALPACA_SECRET_KEY
fi
if [ -f /run/secrets/alpaca_paper_trade ]; then
  # Read paper/live mode flag from the Docker/K8s secrets mount.
  ALPACA_PAPER_TRADE="$(cat /run/secrets/alpaca_paper_trade)"
  # Export so child processes (the MCP server) can read it.
  export ALPACA_PAPER_TRADE
fi

# fastmcp >= 3.4 rejects unknown Host headers with 421 (DNS-rebinding protection) when
# bound to 0.0.0.0. Allow only the internal service name used by llm-provost and loopback;
# override with FASTMCP_HTTP_ALLOWED_HOSTS (JSON list) if the service is renamed.
FASTMCP_HTTP_ALLOWED_HOSTS="${FASTMCP_HTTP_ALLOWED_HOSTS:-[\"alpaca-mcp:8088\",\"127.0.0.1:8088\",\"localhost:8088\"]}"
export FASTMCP_HTTP_ALLOWED_HOSTS

# Inform startup logs that process handoff is about to happen.
echo "[entrypoint] Starting MCP Server with streamable-http transport..."
# Replace shell process with the MCP server process (PID 1 handoff).
# Binding to 0.0.0.0 is intentional in containers so mapped ports are reachable.
# Because this exposes all container interfaces, enforce access controls via network policy/firewalls.
# This entrypoint does not add network auth controls at bind time; rely on upstream proxy/platform controls.
# Application-level authentication/authorization should also be enforced by the deployed stack.
exec alpaca-mcp-server --transport streamable-http --host 0.0.0.0 --port 8088
