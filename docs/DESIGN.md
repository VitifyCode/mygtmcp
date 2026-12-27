# Design: a backend for coding agents

This repo has two layers. Read this before changing either.

## The two layers

| Layer | Package | State |
| --- | --- | --- |
| The MCP server | `Claude-MCP` | In use. `ClaudeMcpServer` exposes thirteen tools over HTTP (`evaluate`, `getMethodSource`, `getReferences`, `getImplementors`, `defineMethod`, ...), built on GT's `GtLMcpServer`. It listens on 127.0.0.1 unless told otherwise. |
| The agent API | `VitifyCode-AgentApi` | Contracts only. Nothing calls it yet. |

The agent API exists because exploring code through the MCP tools takes many small calls: one for the senders, one per sender's source, one for each class. The plan is that an agent sends one script to `evaluate`, the script talks to one object, `AgentApi`, and one answer comes back.

## The contracts

Three classes, pinned by the examples in `VitifyCode-AgentApi-Examples`.

- **`AgentResult`** is what every call answers: a `text`, `isError`, and `truncated`. Text over `AgentResult maxTextSize` (8,000 characters) is cut and ends with a mark telling the agent to ask for less. `AgentResult sortedLines:` gives lists one order, so the same answer always reads the same. This class is implemented.
- **`AgentApi`** has ten selectors and no more:
  - looking up: `sendersOf:limit:`, `implementorsOf:`, `referencesTo:`, `examplesFor:`, `classSummaryOf:`, `contextFor:depth:`
  - changing and running: `compile:in:category:`, `runExample:in:`, `runExamplesIn:`, `diffSinceBaseline`

  Each answers an `AgentResult`. Class and selector arguments are symbols or strings. Today each one answers "not implemented".
- **`AgentErrorSummary`** turns an exception or a failed example into a short text an agent can act on: `fromException:`, `fromExampleResult:`, `asAgentText`. Today it is a shell.

`contracts/verification-verdict.schema.json` is the fourth contract: what a verification run writes about a commit.

## Rules for changing them

- **To implement a selector**, replace its `...IsAShell` example in `AgentApiExamples` with real examples, see them fail, then write the code. The examples go in a commit of their own, first.
- **To change the protocol** (a new selector, a different argument, a new field on `AgentResult`), change `AgentApiExamples>>apiHasTenSelectors` or the `AgentResult` examples in a commit of their own, before any code that relies on the change. Other work is built against these shapes at the same time.
- **Never put a failing example on the main branch.** The CI hub runs every example of every repo on every pull request, so one red example blocks them all.
- **Helper methods on `AgentApi`** start with `private`, so the ten stay the public protocol.

## The fixture

`VitifyCode-AgentApi-Fixtures` is a six-class domain with facts stated in `AgentFixture`'s class comment: three implementors and three senders of `area`, and three scratch examples (one green, one red, one erroring). Examples for lookups and example runs assert on these facts; do not point them at real application classes, whose senders change.

The red and erroring examples exist only inside `AgentFixture withScratchExamplesDo:`, in a class and package removed after the block. Keep it that way, for the reason above.

## What is deliberately not here

- No authentication and no sandbox: see `SECURITY.md`.
- No file writing by the agent. Code changes go into the image. `AgentApi >> compile:in:category:` then has `AgentTonelExport` rewrite the Tonel file of the changed class under `src/`, so the files an agent reads are never behind the image; Iceberg still writes everything on commit. Changes made in the image any other way reach the files on commit only.
- No knowledge of GitHub, pull requests or CI. That lives in VitifyCode-CI.
