# MyGtMcp

A [Glamorous Toolkit](https://gtoolkit.com/) MCP server for [Claude Code](https://docs.anthropic.com/en/docs/agents-and-tools/claude-code/overview) and OpenAI Codex. Exposes GT tools (evaluate, getMethodSource, getReferences, listPages, etc.) over MCP so Claude Code can interact with your live GT image.

## Screenshots

### MCP Server Status in GT

![MCP Server Status](screenshots/mcp-server-status.png)

### Claude Code Smoke Test

![Claude Code Smoke Test](screenshots/claude-code-smoke-test.png)

## Installation

```st
Metacello new
	repository: 'github://dweinstein/mygtmcp/src';
	baseline: 'MyGtMcp';
	load
```

## Load Lepiter

After installing with Metacello, you will be able to execute

```st
#BaselineOfMyGtMcp asClass loadLepiter
```

## Add to Claude Code

```
claude mcp add --transport http gtmcp http://localhost:3030
```

## Add to OpenAI Codex

```
codex mcp add gtmcp --url http://localhost:3030/mcp
```

## Warning

This launches an MCP server on a port and gives arbitrary code execution like evaluate to whoever is using it, without any authorization or authentication.

The server listens on the loopback address (127.0.0.1) only, so only processes on the same machine can reach it. Claude Code and Codex on that machine connect to `localhost` as before.

If the client is on another machine, or outside the container the image runs in (a published Docker port, for instance), opt in before starting:

```st
ClaudeMcpServer default
	listenOnAllInterfaces;
	start
```

Anyone who can reach the port can then execute code in the image, so do this only on a network you control.

## AgentApi contracts

`src/VitifyCode-AgentApi` is a backend for coding agents: an agent sends one Smalltalk script to the `evaluate` tool, the script talks to one object, `AgentApi` (ten selectors, each answering an `AgentResult`), and one short answer comes back. Errors come back as short summaries (`AgentErrorSummary`), and a script that hangs is stopped by a timeout. `docs/AGENT-API.md` is the guide for agents; `docs/DESIGN.md` explains the pieces and the rules for changing them. `src/VitifyCode-AgentApi-Fixtures` is a tiny domain with known facts that the examples in `src/VitifyCode-AgentApi-Examples` assert on. `contracts/` has the JSON schema of a verification verdict.

