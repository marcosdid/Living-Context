---
name: update-context
description: Use when the user wants to update the living context vault after significant code changes — phrases like "atualize o context", "update memory bank", "sync vault", "registra essa mudança no context", "the vault is stale". Reads ONLY vault files mapped from the git diff via .claude/instructions/context-living.md (NOT all vault files). Proposes diffs for user confirmation before applying. Updates changelog and activeContext.md; offers to create ADR when architectural decision is detected.
---

# Update Context v2

## What this skill does

Targeted update of the living-context vault after significant code changes. Unlike v1, does NOT read "all vault files" — uses the canonical mapping in `.claude/instructions/context-living.md` to route diffs to specific vault files.

## Guard

If `context/` does NOT exist OR no `<!-- BEGIN: Living Context -->` marker in CLAUDE.md, STOP. Tell the user:

> "No living context vault detected. Run `/living-context` first."

## 7-step targeted update flow

### Step 1: Discover delta

Run `git log -1 --format=%H` and locate the last changelog entry date in `context/changelog.md` (grep the first `^## YYYY-MM-DD` heading). If found, get all commits since that date:

```bash
git log --since="<last-changelog-date>" --name-only --format="" | sort -u
```

If no changelog entry exists yet (fresh vault), use `git diff --name-only HEAD~5..HEAD` as a fallback delta.

Output: list of changed file paths.

### Step 2: Apply significance filter

Drop files matching:
- Path globs: `**/*.lock`, `**/package-lock.json`, `**/pnpm-lock.yaml`, `**/yarn.lock`, `**/Cargo.lock`, `**/poetry.lock`, `**/Gemfile.lock`
- Test-only: `**/*_test.*`, `**/*.spec.*`, `**/tests/**`, `**/__tests__/**`
- Formatting: detect via `git diff <file>` — if all hunks are whitespace-only, drop.
- Comments-only: detect via `git diff <file> | grep -vE "^[+-]\s*(//|#|/\*|\*)" | grep -v "^[+-]"` returning empty.

Output: filtered list of significant changes.

### Step 3: Map to vault files

For each significant diff, consult `.claude/instructions/context-living.md`:
- Read the mapping table.
- For each diff file, infer the change category (new route, schema migration, new module, etc.) — use heuristics on path + diff content.
- Look up the corresponding vault file(s) in the mapping table.

**Fallback for unmapped diffs:** if a diff doesn't match any row in the mapping table, **resolve it in this step before Step 4 runs** (don't silently skip, don't revert to "read all vault files"). For each unmapped diff, immediately ask the user via `AskUserQuestion` with three options:
- (a) "Pular — só registrar em changelog" (no vault file read for this diff)
- (b) "Especificar arquivos do vault manualmente para esta mudança" (user names the target files; add them to the targeted-read list)
- (c) "Sugerir nova linha em `context-living.md` para este tipo de mudança" (add the diff's file path(s) to the list now, propose adding a row to the mapping table in Step 6)

The user's choice resolves the entry before continuing. Step 4 then reads exactly the targeted-read list as finalized here.

Output: deduplicated list of vault files that need updates. All unmapped diffs have been resolved (skipped, manually routed, or queued for mapping-table addition).

### Step 4: Read targeted vault files

Read ONLY the files in the list from Step 3. Do NOT read other vault files. This is the critical token-budget improvement vs. v1.

### Step 5: Propose diffs

For each vault file, draft the update locally (don't write yet). Show the user via diff format (use `Edit` tool dry-run style or manual diff print):

```
=== Proposed update to context/<file>.md ===
<diff>

Confirma? (s/n/editar)
```

Use `AskUserQuestion` per file with options: "Aplicar", "Pular", "Editar manualmente".

### Step 6: Apply confirmed updates

For each confirmed diff:
1. Apply via `Edit` tool.
2. **Prepend** entry to the top of `context/changelog.md` (newest-first — keeps Step 1's "first `## YYYY-MM-DD` heading" baseline correct on the next run):
   ```markdown
   ## YYYY-MM-DD — <título derivado do diff>

   - **Tipo:** <feat|fix|refactor|infra|docs|decision|gotcha>
   - **Arquivos do vault:** <list>
   - **Código tocado:** <list de paths>
   - **ADR:** [[adrs/000N-<slug>]] (se criada — ver passo 6.5)
   - **Notas:** <texto curto>
   ```
3. **Bump `context/activeContext.md`** seção "Decisões recentes" se houver decisão arquitetural ou de produto detectada.

**6.5 — Detecção de decisão arquitetural:** se o diff toca:
- Schema do banco (migrations dir)
- Signature pública (export movido entre módulos)
- Adição/remoção de lib do core (`package.json`/`pyproject.toml` deps maiores)
- Mudança em padrão de arquitetura (ex: introdução de feature flag system)

Pergunte ao usuário (`AskUserQuestion`):
> "Detectei possível decisão arquitetural: <descrição>. Criar ADR?"
- Opções: "Sim — cria ADR", "Não — só changelog", "Marcar para depois (gotcha em activeContext.md)"

Se "Sim", crie `context/adrs/NNNN-<slug>.md` (NNNN = próximo número disponível) a partir do template 7, pré-preenchido com:
- **Status:** 🟡 Partial
- **Data:** hoje
- **Context:** placeholder com o resumo do diff
- **Decisão:** placeholder com a mudança principal extraída
- **Alternativas:** TODO
- **Consequências:** TODO

### Step 7: Mini-validate

Rode subset dos checks de `/context-status` SÓ nos arquivos tocados:
- Check 2 (refs `path:line` quebradas) — para cada arquivo do vault tocado
- Check 9 (>400 LOC) — para cada arquivo do vault tocado
- Check 10 (glossary identifiers que não existem) — só se glossary foi tocado

Reporte achados. NÃO conserte automaticamente.

## Exit

Imprimir resumo:
- Quantos arquivos do vault foram atualizados (e quais)
- ADR(s) criada(s) (se houver)
- Achados do mini-validate (se houver)
- Próximo passo sugerido: "Commit: `git add context/ && git commit -m 'docs(vault): sync após <descrição curta>'`"
