#!/usr/bin/env bash
# Living Context — Stop hook (nag opcional, fail-open).
# Comentado por default em settings.json mesmo com opt-in.
set +e

[ -n "$LIVING_CONTEXT_DISABLE" ] && exit 0

VAULT="${LIVING_CONTEXT_VAULT:-context}"

if command -v git >/dev/null 2>&1 && git rev-parse --git-dir >/dev/null 2>&1; then
  MODIFIED=$(( $(git diff --name-only 2>/dev/null | wc -l) + $(git diff --cached --name-only 2>/dev/null | wc -l) ))
  if [ "$MODIFIED" -gt 5 ]; then
    LAST=$(grep -m 1 -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' "$VAULT/changelog.md" 2>/dev/null)
    echo "⚠️  ${MODIFIED} arquivos modificados não-comitados. Considere /update-context."
    echo "   Último vault update: ${LAST:-desconhecido}."
  fi
fi

exit 0
