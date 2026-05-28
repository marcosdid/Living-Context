#!/usr/bin/env bash
# Living Context — digest hook (SessionStart + PreCompact). Fail-open.
# stdout é anexado ao contexto da sessão pelo Claude Code.
set +e

[ -n "$LIVING_CONTEXT_DISABLE" ] && exit 0

VAULT="${LIVING_CONTEXT_VAULT:-context}"

if [ -f "$VAULT/activeContext.md" ]; then
  echo "===== $VAULT/activeContext.md ====="
  cat "$VAULT/activeContext.md" 2>/dev/null
  echo ""
fi

if [ -f "$VAULT/changelog.md" ]; then
  echo "===== $VAULT/changelog.md (entradas mais recentes) ====="
  sed -n '/^## /,$p' "$VAULT/changelog.md" 2>/dev/null | head -n 20
  echo ""
fi

if command -v git >/dev/null 2>&1 && git rev-parse --git-dir >/dev/null 2>&1; then
  echo "===== git status (short) ====="
  git status --short 2>/dev/null | head -n 30
  echo ""
  echo "===== últimos 3 commits ====="
  git log --oneline -n 3 2>/dev/null
  echo ""
fi

exit 0
