# Repository notes

Read `CODEMAP.md` first: one line per class of every package under `src/`, with its selectors. It tells you where things are before you open a file.

`CODEMAP.md` is generated from the code by `AgentCodeMap`; do not edit it by hand. After a commit that adds, removes or renames a class or a method, or changes the first sentence of a class comment, run `scripts/check-codemap.sh --update` and commit the result. `scripts/check-codemap.sh` alone says whether the committed map is fresh (it needs `GT_AGENT` and `GT_BASE`, see its header). Nothing runs it automatically.

Before changing code here, also read:

- `docs/DESIGN.md`: the two layers (the MCP server, the agent API), the contracts other work is built against, and the rules for changing them.
- `docs/AGENT-API.md`: how an agent asks the image about its code. One script to the `evaluate` tool, the twelve `AgentApi` selectors, what an error answer looks like and what the timeout cannot stop.
- `docs/SECURITY.md`: this server executes whatever it is sent. What that means, who may reach it, what you may do without asking and what needs a person.

Work test-first: examples in a commit of their own, seen failing, then the code. Never leave a failing example on the main branch.
