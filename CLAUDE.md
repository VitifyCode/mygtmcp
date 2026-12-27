# Repository notes

Before changing code here, read:

- `docs/DESIGN.md`: the two layers (the MCP server, the agent API), the contracts other work is built against, and the rules for changing them.
- `docs/SECURITY.md`: this server executes whatever it is sent. What that means, who may reach it, what you may do without asking and what needs a person.

Work test-first: examples in a commit of their own, seen failing, then the code. Never leave a failing example on the main branch.
