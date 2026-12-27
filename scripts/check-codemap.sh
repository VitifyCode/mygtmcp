#!/usr/bin/env bash
# check-codemap.sh [--update]: is the committed CODEMAP.md the map of the committed code?
#
# Starts a working copy of a GT image, loads this repo's HEAD commit (only what is
# committed), has AgentCodeMap generate the map of every package under src/, and compares
# it with CODEMAP.md as committed at HEAD. With --update it writes the fresh map to
# CODEMAP.md in the working tree instead, for you to commit.
#
#   GT_AGENT  path of VitifyCode-CI's agent/gt-agent.sh           (required)
#   GT_BASE   a base image that gt-agent.sh can start              (required)
#   GT_PORT   port for the working copy's MCP server               (default 3107)
#
# Exit: 0 fresh (or updated), 1 missing or stale, 2 the check could not run.
# Nothing runs this automatically. It starts an image, so where only one image may run
# at a time, call it under that lock.
set -uo pipefail

REPO=$(cd "$(dirname "$0")/.." && pwd)
UPDATE=no
[ "${1:-}" = "--update" ] && UPDATE=yes
[ -n "${GT_AGENT:-}" ] || { echo "check-codemap: set GT_AGENT to the path of agent/gt-agent.sh in VitifyCode-CI" >&2; exit 2; }
[ -n "${GT_BASE:-}" ] || { echo "check-codemap: set GT_BASE to a base image for gt-agent.sh" >&2; exit 2; }
[ -x "$GT_AGENT" ] || { echo "check-codemap: no executable at $GT_AGENT" >&2; exit 2; }

# Every package of the repo: the folders of src/ that hold a package.st, sorted.
PACKAGES=$(cd "$REPO" && git ls-tree -r --name-only HEAD -- src | sed -n 's|^src/\([^/]*\)/package\.st$|\1|p' | LC_ALL=C sort)
[ -n "$PACKAGES" ] || { echo "check-codemap: no package under src/ at HEAD" >&2; exit 2; }
LITERAL=$(printf "'%s' " $PACKAGES)

TMP=$(mktemp -d)
WORK=$TMP/image
trap '"$GT_AGENT" stop "$WORK" >/dev/null 2>&1; rm -rf "$TMP"' EXIT

"$GT_AGENT" start "$GT_BASE" "$WORK" "${GT_PORT:-3107}" >/dev/null || { echo "check-codemap: the image did not start" >&2; exit 2; }
"$GT_AGENT" load "$WORK" "$REPO" >/dev/null || { echo "check-codemap: could not load $REPO" >&2; exit 2; }
"$GT_AGENT" eval "$WORK" "'$TMP/fresh.md' asFileReference writeStreamDo: [ :stream | stream nextPutAll: (AgentCodeMap forPackages: #($LITERAL)) text ]. 'written'" >/dev/null \
  && [ -s "$TMP/fresh.md" ] || { echo "check-codemap: the image did not generate the map" >&2; exit 2; }

if [ "$UPDATE" = yes ]; then
  cp "$TMP/fresh.md" "$REPO/CODEMAP.md"
  echo "CODEMAP.md written from $(cd "$REPO" && git rev-parse --short HEAD); commit it."
  exit 0
fi

if ! (cd "$REPO" && git show HEAD:CODEMAP.md) > "$TMP/committed.md" 2>/dev/null; then
  echo "STALE: no CODEMAP.md is committed. Run scripts/check-codemap.sh --update and commit it."
  exit 1
fi
if diff -u "$TMP/committed.md" "$TMP/fresh.md" > "$TMP/diff"; then
  echo "FRESH: CODEMAP.md is the map of $(cd "$REPO" && git rev-parse --short HEAD)."
  exit 0
fi
echo "STALE: CODEMAP.md differs from the map of the committed code. Run scripts/check-codemap.sh --update and commit it."
cat "$TMP/diff"
exit 1
