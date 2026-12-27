# Repository notes

Read `CODEMAP.md` first: one line per class of every package under `src/`, with its selectors. It tells you where things are before you open a file.

`CODEMAP.md` is generated from the code by `AgentCodeMap`; do not edit it by hand. After a commit that adds, removes or renames a class or a method, or changes the first sentence of a class comment, run `scripts/check-codemap.sh --update` and commit the result. `scripts/check-codemap.sh` alone says whether the committed map is fresh (it needs `GT_AGENT` and `GT_BASE`, see its header). Nothing runs it automatically.

Do not edit the files under `src/` by hand: `.claude/settings.json` refuses it. Change code in the image, through `AgentApi >> compile:in:category:`; it rewrites the Tonel file of the class it changed (`AgentTonelExport`), so the files are what the image holds. `scripts/check-src-readonly.sh` says whether the rule is in place.

Before changing code here, also read:

- `docs/DESIGN.md`: the two layers (the MCP server, the agent API), the contracts other work is built against, and the rules for changing them.
- `docs/SECURITY.md`: this server executes whatever it is sent. What that means, who may reach it, what you may do without asking and what needs a person.

Work test-first: examples in a commit of their own, seen failing, then the code. Never leave a failing example on the main branch.
