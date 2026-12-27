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

`src/VitifyCode-AgentApi` holds the seams of a backend for coding agents, as contract shells: `AgentApi` (ten selectors, each answering an `AgentResult`), `AgentResult` (text, error flag, one size cap) and `AgentErrorSummary`. Every `AgentApi` selector answers "not implemented" for now. `src/VitifyCode-AgentApi-Fixtures` is a tiny domain with known senders, implementors and examples to assert on, and `src/VitifyCode-AgentApi-Examples` pins all of it. `contracts/` has the JSON schema of a verification verdict.

To implement a selector, replace its `...IsAShell` example in `AgentApiExamples` with real examples first. A change to the protocol itself goes in a commit of its own.

