#!/usr/bin/env bash
# dependency-guard.sh <repo-root> — keeps the GLAW core zero-dependency. Two independent checks;
# each one fails on its own (no `! pipeline` under set -e, which bash ignores).
#   1. package manifests only inside the directories in package-manifest-allowlist.txt
#   2. no third-party Python imports in the core (bin lib federal-trial-counsel seats docx)
set -uo pipefail
ROOT="${1:-.}"; cd "$ROOT" || exit 2
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ALLOW="${DEP_GUARD_ALLOWLIST:-$HERE/package-manifest-allowlist.txt}"
status=0

allowed_dirs="$(sed -e 's/#.*//' -e 's/[[:space:]]*$//' -e '/^$/d' "$ALLOW")"
bad_manifests=""
while IFS= read -r f; do
  [ -z "$f" ] && continue
  d="$(dirname "${f#./}")"
  if ! printf '%s\n' "$allowed_dirs" | grep -qxF "$d"; then bad_manifests="$bad_manifests$f"$'\n'; fi
done < <(find . \( -name node_modules -o -name .git -o -name .venv \) -prune -o \
          \( -name requirements.txt -o -name pyproject.toml -o -name package.json \
             -o -name package-lock.json -o -name yarn.lock -o -name pnpm-lock.yaml \) -type f -print)
if [ -n "$bad_manifests" ]; then
  echo "FAIL: package manifest outside the allowed side-app directories:" >&2
  printf '%s' "$bad_manifests" | sed 's/^/  /' >&2
  status=1
else
  echo "ok: package manifests only in allowed side apps"
fi

core=""; for d in bin lib federal-trial-counsel seats docx; do [ -d "$d" ] && core="$core $d"; done
imports="$(grep -rIEn '^\s*(from|import)\s+(pydantic|pandas|lxml|defusedxml|pypdf|PyPDF2|pypdfium2|litellm|polars|fastapi|uvicorn|google|googleapiclient|openpyxl|docxtpl|eyecite|jsonschema|juriscraper|requests)\b' $core 2>/dev/null)"
if [ -n "$imports" ]; then
  echo "FAIL: third-party Python import in the zero-dependency core:" >&2
  printf '%s\n' "$imports" | sed 's/^/  /' >&2
  status=1
else
  echo "ok: no third-party Python imports in the core"
fi
exit "$status"
