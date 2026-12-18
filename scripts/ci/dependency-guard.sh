#!/usr/bin/env bash
# dependency-guard.sh <repo-root> — keeps the GLAW core zero-dependency. Two independent checks;
# each one fails on its own (no `! pipeline` under set -e, which bash ignores).
#   1. package manifests only inside the directories in package-manifest-allowlist.txt
#   2. no third-party Python imports in the core (bin lib federal-trial-counsel seats docx)
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"   # before cd: the script's own folder, however it was called
ROOT="${1:-.}"; cd "$ROOT" || exit 2
ALLOW="${DEP_GUARD_ALLOWLIST:-$HERE/package-manifest-allowlist.txt}"
status=0

# Fail closed: a scanner that errors is a failure, never "nothing found".
[ -r "$ALLOW" ] || { echo "FAIL: allowlist $ALLOW is missing or unreadable" >&2; exit 2; }
allowed_dirs="$(sed -e 's/#.*//' -e 's/[[:space:]]*$//' -e '/^$/d' "$ALLOW")" || { echo "FAIL: could not read $ALLOW" >&2; exit 2; }
MANIFESTS="$(mktemp)"; ERR="$(mktemp)"; trap 'rm -f "$MANIFESTS" "$ERR"' EXIT
find . \( -name node_modules -o -name .git -o -name .venv \) -prune -o \
     \( -name requirements.txt -o -name pyproject.toml -o -name package.json \
        -o -name package-lock.json -o -name yarn.lock -o -name pnpm-lock.yaml \) -type f -print > "$MANIFESTS" 2> "$ERR"
frc=$?
if [ "$frc" -ne 0 ]; then echo "FAIL: manifest scan (find) failed with exit $frc:" >&2; sed 's/^/  /' "$ERR" >&2; exit 2; fi
bad_manifests=""
while IFS= read -r f; do
  [ -z "$f" ] && continue
  d="$(dirname "${f#./}")"
  if ! printf '%s\n' "$allowed_dirs" | grep -qxF "$d"; then bad_manifests="$bad_manifests$f"$'\n'; fi
done < "$MANIFESTS"
if [ -n "$bad_manifests" ]; then
  echo "FAIL: package manifest outside the allowed side-app directories:" >&2
  printf '%s' "$bad_manifests" | sed 's/^/  /' >&2
  status=1
else
  echo "ok: package manifests only in allowed side apps"
fi

core=""; for d in bin lib federal-trial-counsel seats docx; do [ -d "$d" ] && core="$core $d"; done
if [ -z "$core" ]; then echo "FAIL: none of the core directories (bin lib federal-trial-counsel seats docx) exist; nothing to scan" >&2; exit 2; fi
# grep: 0 = matches (bad), 1 = no matches (good), anything else = the scan itself failed (fail closed).
imports="$(grep -rIEn '^\s*(from|import)\s+(pydantic|pandas|lxml|defusedxml|pypdf|PyPDF2|pypdfium2|litellm|polars|fastapi|uvicorn|google|googleapiclient|openpyxl|docxtpl|eyecite|jsonschema|juriscraper|requests)\b' $core 2> "$ERR")"
grc=$?
if [ "$grc" -gt 1 ]; then
  echo "FAIL: import scan (grep) failed with exit $grc:" >&2; sed 's/^/  /' "$ERR" >&2; status=1
elif [ -n "$imports" ]; then
  echo "FAIL: third-party Python import in the zero-dependency core:" >&2
  printf '%s\n' "$imports" | sed 's/^/  /' >&2
  status=1
else
  echo "ok: no third-party Python imports in the core"
fi
exit "$status"
