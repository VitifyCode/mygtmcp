#!/usr/bin/env bash
# check-src-readonly.sh: do the project's Claude Code settings refuse edits of the Tonel files?
#
# Code under src/ is changed in the image, through AgentApi, and AgentTonelExport rewrites
# the files; an agent must not edit them by hand. For Claude Code that is a deny rule in
# .claude/settings.json: "Edit(/src/**)". Edit rules cover every built-in tool that changes
# a file (Edit, Write, NotebookEdit), and a single leading slash anchors the pattern at the
# project root (https://code.claude.com/docs/en/permissions).
#
# This check reads the Edit deny rules anchored at the project root and matches them, with
# git's own gitignore matcher (the semantics the rules have), against every committed
# src/**/*.st and against the path of a class and of an extension that do not exist yet.
# It also checks that the rules leave the files outside src/ editable.
# It does not start an agent: it shows the rule is there and covers the paths, not that
# Claude Code refuses the edit. Rules written as //absolute or ~/home paths are not read.
#
# Exit: 0 covered, 1 not covered, 2 the check could not run. Needs git and jq.
set -uo pipefail

REPO=$(cd "$(dirname "$0")/.." && pwd)
SETTINGS=$REPO/.claude/settings.json
command -v jq >/dev/null || { echo "check-src-readonly: jq is needed" >&2; exit 2; }
[ -f "$SETTINGS" ] || { echo "NOT COVERED: no .claude/settings.json, so nothing refuses an edit under src/."; exit 1; }
jq -e . "$SETTINGS" >/dev/null 2>&1 || { echo "NOT COVERED: .claude/settings.json is not valid JSON."; exit 1; }

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
git init -q "$TMP/probe" || { echo "check-src-readonly: git init failed" >&2; exit 2; }
# The patterns of Edit(...) deny rules that start with exactly one slash.
jq -r '.permissions.deny[]? | select(type == "string") | select(startswith("Edit(") and endswith(")")) | .[5:-1]
       | select(startswith("/") and (startswith("//") | not))' "$SETTINGS" > "$TMP/probe/.gitignore"
[ -s "$TMP/probe/.gitignore" ] || { echo "NOT COVERED: permissions.deny has no Edit(/...) rule."; exit 1; }
covered() { (cd "$TMP/probe" && git check-ignore --no-index -q -- "$1"); }

FAILED=0
COUNT=0
while IFS= read -r path; do
  COUNT=$((COUNT + 1))
  covered "$path" || { echo "NOT COVERED: $path"; FAILED=1; }
done < <(cd "$REPO" && git ls-files -- 'src/*.st'; echo "src/Some-New-Package/SomeNewClass.class.st"; echo "src/Some-New-Package/Object.extension.st")
for path in CLAUDE.md CODEMAP.md docs/DESIGN.md scripts/check-codemap.sh .claude/settings.json; do
  covered "$path" && { echo "TOO WIDE: the deny rules also refuse edits of $path"; FAILED=1; }
done
[ "$FAILED" = 0 ] || exit 1
echo "COVERED: $(tr '\n' ' ' < "$TMP/probe/.gitignore" | sed 's/ $//') refuses edits of $COUNT Tonel paths under src/ and of nothing outside it."
