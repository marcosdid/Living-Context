---
name: context-status
description: Use when the user wants to audit the living context vault — phrases like "context status", "audit vault", "verifica saúde do vault", "check context drift", "is the vault stale". READ-ONLY — never modifies any file. Reports drift, broken refs, invalid ADRs, orphan files, violated invariants with severity (🚨 broken / ⚠️ stale / ℹ️ informational). Does not auto-fix.
---

# Context Status v2 — Health Check (read-only)

## What this skill does

10 checks against `context/` and the canonical mapping. Produces a structured report grouped by severity. **Never modifies files.**

## Guard

If `context/` does NOT exist, STOP and tell user to run `/living-context` first.

## The 10 checks

For each check, the skill collects findings with: file path, line (if applicable), severity, suggested fix (one-liner).

### Check 1: `activeContext.md` is stale

Run: `find context/activeContext.md -mtime +7`
If output is non-empty → finding with severity ⚠️ stale, message "activeContext.md last modified >7 days ago — likely drifted from reality".

### Check 2: Broken `path/file.ts:NN` refs

Grep across all vault `.md` files for code refs. A real ref has a path with at least one `/` segment, a known source/config extension, and a line number — the `/` requirement avoids matching `host.tld:port` URLs (e.g. `example.com:80`) as broken refs:
```bash
grep -rEohn "([A-Za-z0-9_.-]+/)+[A-Za-z0-9_.-]+\.(ts|tsx|js|jsx|mjs|cjs|py|go|rs|kt|kts|swift|java|rb|php|c|cc|cpp|h|hpp|cs|scala|sql|ya?ml|json|toml|sh|md):[0-9]+" context/ | sort -u
```
For each ref `path:line`:
- Check file exists from repo root: `[ -f "$path" ]`
- If exists, check line number is within file: `[ "$line" -le "$(wc -l < "$path")" ]`
- If either fails → finding with severity 🚨 broken.

### Check 3: Broken wikilinks `[[note]]`

Grep for `\[\[[a-zA-Z0-9_-]+\]\]` in vault. For each, check if target file exists (try `.md` extension if needed, search vault tree). Broken → 🚨.

### Check 4: ADR missing `Status:` or `Data:`

For each `context/adrs/*.md` except `README.md` (the `*.md` glob does not recurse into `archived/`). The README is the ADR index/legend and legitimately has no `Status:`/`Data:` bullet, so it must be skipped or it produces a false 🚨 on every vault:
```bash
for f in context/adrs/*.md; do
  [ "$(basename "$f")" = "README.md" ] && continue
  grep -q "^- \*\*Status:\*\*" "$f" || echo "$f: missing Status"
  grep -q "^- \*\*Data:\*\*"   "$f" || echo "$f: missing Data"
done
```
Each printed file → 🚨 invalid ADR.

### Check 5: ADR superseded chain broken

For each ADR with `Status:` matching `Superseded by NNNN` (regex on text), verify `adrs/NNNN-*.md` exists. Missing → 🚨 broken chain.

### Check 6: Runbook orphan

For each `context/runbooks/*.md` (excluding `README.md`), grep all of `context/` for any link to it (`runbooks/<filename>` or `[[<basename>]]`). No reference found anywhere → ℹ️ informational orphan.

### Check 7: Domain file orphan

Same as Check 6, for each file in `context/<domain>/*.md`.

### Check 8: "Em andamento" sem atividade

Grep changelog and `progress.md` (if exists) for "em andamento" / "in progress" status. For each, find last related entry by date. If >14 days ago → ⚠️ stale.

### Check 9: Vault file exceeds 400 LOC

```bash
find context/ -name "*.md" -exec wc -l {} \; | awk '$1 > 400 {print $2, $1}'
```
Each match → ⚠️ invariant violation.

### Check 10: Glossary identifier missing from code

For each row in `context/glossary.md` "Identifier" column, grep the codebase (excluding `node_modules/`, `dist/`, etc.) for that identifier. No match → ⚠️ drift (identifier removed from code but still in glossary).

## Output format

```markdown
# Context Status Report — YYYY-MM-DD HH:MM

## 🚨 Broken (N findings) — fix immediately

- **<finding 1>** — `<path>` — `<suggestion>`
- ...

## ⚠️ Stale / invariants violated (N findings) — fix soon

- ...

## ℹ️ Informational (N findings) — review when convenient

- ...

## Summary

- Total checks run: 10
- Findings: <count by severity>
- Vault health: <Excellent | Good | Drifting | Critical>

Run `/update-context` to address recent code changes, or fix manually per the suggestions above.
```

## Exit

Imprimir relatório. Não modificar nenhum arquivo. Não rodar `/update-context` automaticamente.
