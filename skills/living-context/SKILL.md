---
name: living-context
description: Use when the user wants to "create a living context", "set up project documentation as a living vault", "configure context-v2", "crie um living context", "configure a memória do projeto", "second brain do projeto", or any variant. Creates a context/ vault with CONTEXT.md (intent index), activeContext.md (always-present current state), ADRs, runbooks, glossary, and domain folders. Installs a Living Context block in CLAUDE.md plus .claude/instructions and .claude/rules for deterministic auto-load. Optionally installs fail-open hooks for SessionStart/PreCompact auto-injection. Use this skill BEFORE editing code on a new project that lacks any context/ vault.
---

# Living Context v2 — Create

## What this skill does

Scaffolds a complete living-context vault and installs the v2 contract in the user's project. Three coordinated artifacts:

1. **Vault** (`context/`) — markdown documentation in PT-BR (default).
2. **Contract** (`CLAUDE.md` block + `.claude/instructions/*`) — rules Claude reads.
3. **Enforcement** (`.claude/hooks/*` — optional) — fail-open scripts injecting vault content automatically.

## Guard (refuse and redirect)

If `context/` exists OR the CLAUDE.md `<!-- BEGIN: Living Context ... -->` marker exists, STOP. Tell the user:

> "Already initialized. Use `/update-context` to sync changes or `/context-status` to audit."

## When to use

Trigger phrases (auto-detection via `description:` above): "living context", "context vault", "second brain", "set up project documentation", "crie um living context", "configure a memória do projeto", "context-v2".

Manual: `/living-context` slash command.

## Phase 1 — Discovery + decisions

> **Plan mode check (do this first).** If the session is in plan mode, do NOT write any files. Run discovery (steps 1–4), present the scaffold plan (step 5), and defer the writing phases (2–6) until the user exits plan mode. The vault is created only after ExitPlan.

1. **Scan the project root.** Read top-level files: `package.json`, `pyproject.toml`, `Cargo.toml`, `go.mod`, `pubspec.yaml`, `Gemfile`, `composer.json`, `mix.exs`, `*.csproj`, `pom.xml`, `build.gradle`, plus `README.md` if present. Do NOT recursively scan source code in this phase — stay shallow.

2. **Detect project type heuristically:**
   - `next.config.*` or `app/` + `package.json` with `next` dep → **Web fullstack** (Next.js)
   - `package.json` with NestJS / Express / Fastify dep + no `app/` dir → **Backend API** (Node)
   - `pyproject.toml` with FastAPI / Django dep → **Backend API** (Python)
   - `pubspec.yaml` OR `ios/Runner.xcodeproj` → **Mobile** (Flutter / iOS)
   - `package.json` with `react-native` → **Mobile** (RN)
   - `cli/` directory or `bin/` entry in `package.json` → **CLI / Lib / Plugin**
   - `pipelines/`, `dags/`, `dbt_project.yml`, `airflow.cfg` → **Data pipeline**
   - Else: **Custom** (will ask user explicitly)

3. **Detect monorepo:**
   - Presence of `pnpm-workspace.yaml`, `turbo.json`, `nx.json`, `lerna.json`, or `workspaces` field in root `package.json` → flag as monorepo.

4. **Use `AskUserQuestion` to confirm 4 decisions:**

   **Q1 — Tipo de projeto.** Options based on detection (always include "Custom (eu defino)" as fallback).

   **Q2 — Domínios principais.** Based on detected folders. Allow multiSelect, suggest 2-4 domains. If no domain folders are detected (e.g., a Next.js App Router project with only `app/`, `lib/`, `components/`), fall back to project-type defaults: Web fullstack → `backend`, `frontend`, `domain`; Backend/API → `api`, `domain`, `infra`; Mobile → `mobile`, `backend`, `domain`; CLI/Lib/Plugin → `core`, `cli`, `internals`; Data pipeline → `pipelines`, `models`, `infra`.

   **Q3 — Idioma do vault.** Two options: "PT-BR (default)" and "English". No detection — ask explicitly. Record the answer as `VAULT_LANG` (values: `pt-BR` | `en`).

   **Q4 — Instalar hooks de injeção automática?** Three options:
   - "Sim (recomendado) — auto-wire em .claude/settings.json"
   - "Não — gerar .claude/settings.example.json para ativar depois"
   - "Mostrar mais detalhes antes de decidir" (if chosen, print description from spec Section 8 then re-ask)

   **If monorepo detected, add Q5:**

   **Q5 — Estrutura do vault em monorepo.** Two options:
   - "Vault unificado no root" (recommended for shared-context monorepos)
   - "Vault por sub-projeto + 1 vault root para cross-cutting"

5. **Print scaffold plan.** Show the user (do NOT write any files yet):
   - Detected project type, domains, language, hook decision
   - List of files about to be created (use the inventory from `references/templates.md` numbering)
   - Ask: "Confirma? [s/n]"

6. **Stop if user says no.** Offer to re-run with different decisions.

## Phase 2 — Scaffold

Create the skeleton. Files start empty (with frontmatter and section headers only); content is seeded in Phase 3.

1. **Create directories:**
   ```
   context/
   context/adrs/
   context/adrs/archived/
   context/runbooks/
   context/diagrams/
   .claude/
   .claude/instructions/
   .claude/rules/
   ```
   Plus, for each domain chosen in Q2, create `context/<domain>/` and `.claude/rules/<domain>/`.

   **If Q5 answer was "Vault por sub-projeto + root cross-cutting":** for each detected workspace package (e.g., `apps/<name>`, `packages/<name>`), create the same `context/` tree INSIDE that package's directory. ALSO create a root-level `context/` for cross-cutting decisions. The root vault holds shared ADRs and cross-package runbooks; per-package vaults hold package-specific overview/modules/environment/quality.

2. **Create empty placeholder files** with section headers only:
   - `context/CONTEXT.md` — title + empty "Quero / Vou em" table
   - `context/activeContext.md` — 4 section headers
   - `context/tour.md` — title + empty stack table
   - `context/glossary.md` — title + empty 4-col table
   - `context/changelog.md` — title only
   - `context/adrs/README.md` — title + status legend + empty ADR index
   - `context/runbooks/README.md` — title + empty runbook table
   - `context/diagrams/system-overview.md` — mermaid skeleton
   - `context/adrs/archived/.gitkeep` — empty placeholder so git tracks the (initially empty) `archived/` dir
   - For each domain: `context/<domain>/{overview,modules,environment,quality}.md`

3. **Verify directory tree** matches the tree shown in `references/templates.md` Template 1 (`## Estrutura do vault` section). Use `find context/ -type f | sort`.

## Phase 3 — Seed content

Read `references/templates.md` for exact format strings. For each file, replace placeholders with detected/derived content.

**Note on `VAULT_LANG`:** if `VAULT_LANG = en`, use the English equivalent of all PT-BR seed content throughout this phase. Templates in `references/templates.md` show PT-BR by default; for EN, translate inline (e.g., "Em foco agora" → "In focus now", "Onboarding em andamento" → "Onboarding in progress", "Decisões recentes" → "Recent decisions", "Próximas etapas" → "Next steps", "Gotchas vivos" → "Live gotchas", etc.).

1. **`tour.md`** — extract product description from README.md (first paragraph), stack from package.json dependencies (top 5 by relevance), onboarding from README "Getting Started" or "Installation" section.

2. **`glossary.md`** — scan source files for top ~30 identifiers by frequency, using regex over `.ts`, `.tsx`, `.js`, `.jsx`, `.py`, `.go`, `.rs`, `.kt`, `.swift`:
   - Patterns: `export class`, `export function`, `export const`, `^interface`, `^type`, `def `, `class `, `func `, `pub fn`, `public class`
   - Ignore: `*_test.*`, `*.spec.*`, `node_modules/`, `dist/`, `build/`, `.next/`, `__pycache__/`
   - Output: PT-BR column blank (user fills), EN column = identifier as-is or kebab-cased, Identifier column = actual name + `path/file:line`, Definition blank.

3. **`<domain>/overview.md`** — for each domain, list top-level subdirs and key files. 1-2 sentences each, derived from file/directory names. Leave "Propósito" and "Boundaries" with TODO markers for user to fill.

4. **First ADR (if applicable)** — if codebase shows ONE strongly implicit architectural decision (e.g., monorepo with workspaces, custom auth instead of OAuth, NoSQL chosen over SQL despite relational data), create `adrs/0001-<slug>.md` from template 7, marked `🟡 Partial`, with Context filled and Decision as a TODO ("Document the rationale that led to this choice").

5. **`activeContext.md`** — seed with:
   ```markdown
   ## Em foco agora
   - [ ] Onboarding do living context vault (esta sessão)
   - [ ] Completar TODOs em tour.md, glossary.md, <domain>/overview.md

   ## Decisões recentes (últimos 7 dias)
   _Nenhuma decisão registrada ainda._

   ## Gotchas vivos
   _Nenhum gotcha registrado ainda._

   ## Próximas etapas
   1. Revisar e preencher TODOs deixados nesta sessão.
   2. Criar primeira ADR documentando uma decisão arquitetural recente.
   3. Adicionar runbook para "rodar localmente" e "deploy".
   ```

6. **`CONTEXT.md`** — read template 1 from `references/templates.md`. Substitute:
   - `<ÁREA>` placeholders with actual domain names from Q2 (one row per domain if multiple)
   - `<DOMAIN>` placeholders with the primary domain chosen
   - The directory tree under `## Estrutura do vault` with the actual domain folders created (replace `<DOMAIN>/` entries with real domain names)
   - Write the fully substituted content to `context/CONTEXT.md`.

7. **`runbooks/README.md`** and **`runbooks/add-feature.md`** — create both files from template 8:
   - Create `context/runbooks/add-feature.md` from template 8's second sub-block (the `runbooks/add-feature.md` example). Substitute `<DOMAIN>` with the primary domain name.
   - Create/update `context/runbooks/README.md` with the table listing: `add-feature.md` (linked, with description), plus stubs for `deploy.md`, `rollback.md`, `run-locally.md`, `troubleshoot.md` — all marked "(quando criado)" in the "Quando usar" column, matching the table format in template 8's first sub-block.

8. **`adrs/README.md`** — empty ADR index table (or with 0001 if seeded in step 4).

## Phase 4 — Contract installation

Install the contract in CLAUDE.md and in `.claude/instructions/`.

1. **Insert Living Context block in CLAUDE.md:**
   - If `CLAUDE.md` doesn't exist: create with header `# CLAUDE.md\n\nThis file provides guidance to Claude Code when working with this project.\n\n` + the Living Context block (template 11 from references/templates.md).
   - If `CLAUDE.md` exists without the `<!-- BEGIN: Living Context -->` marker: read the file, locate position after `## Project Overview` heading (or end of frontmatter, or top of file if neither exists), insert block.
   - If marker exists: replace content between markers (idempotent update path — relevant for `/update-context` later, but living-context's Guard should have already refused).
   - Markers to use verbatim:
     - Open: `<!-- BEGIN: Living Context (managed by /living-context plugin v2) -->`
     - Close: `<!-- END: Living Context -->`

2. **Create `.claude/instructions/context-living.md`** from template at `references/instructions/context-living.md.template`. Adapt the table to the project type:
   - For Web fullstack: include rows for "Nova rota HTTP", "Nova página", "Componente compartilhado novo"
   - For Backend API: include rows for "Nova rota HTTP", "Migração de schema DB", "Novo evento publicado"
   - For Mobile: include rows for "Nova tela", "Novo navigation flow", "Novo handler de push notification"
   - For CLI/Lib: include rows for "Novo comando", "Mudança em API pública (export)", "Novo flag/option"
   - Always include the universal rows (decisões, gotchas, etc.).

3. **Create `.claude/instructions/entry-points.md`** from `references/instructions/entry-points.md.template`. Pre-fill the domain tables with detected file paths (use Phase 1's heuristic results).

4. **Create one concrete rule file per domain** in `.claude/rules/<domain>/`. Naming: `<domain>/<topic>.md` where topic is one of: `conventions.md`, `architecture.md`, `state.md`, etc. — choose based on stack heuristic. Seed content:
   - **NestJS detected** → `.claude/rules/<backend-domain>/nestjs-conventions.md` with `paths: ["**/*.controller.ts", "**/*.service.ts", "**/*.module.ts"]` and rule body covering DTOs, validation, exception filters.
   - **Next.js App Router detected** → `.claude/rules/<frontend-domain>/nextjs-app-router.md` with `paths: ["app/**/*.tsx", "app/**/*.ts"]` and rule body covering Server vs Client components, Server Actions.
   - **Prisma detected** → `.claude/rules/<backend-domain>/prisma-conventions.md` with `paths: ["**/*.ts"]` (narrow if possible) and rule body covering query placement, migration workflow.
   - **Unknown stack** → `.claude/rules/<domain>/conventions.md` with `paths:` covering main source dirs and empty body (user fills).

## Phase 5 — Hooks (conditional on Q4 answer)

### If user said YES to hooks

1. **Copy hook scripts:**
   - Copy `references/hooks/digest.sh` → `.claude/hooks/digest.sh`
   - Copy `references/hooks/stop.sh` → `.claude/hooks/stop.sh`
   - Run `chmod +x .claude/hooks/*.sh`

2. **Backup BEFORE any mutation:** if `.claude/settings.json` exists, copy it to `.claude/settings.json.bak` before reading or mutating it. This must run before the merge in step 3. Restore from `.bak` if any error occurs during the merge.

3. **Merge into `.claude/settings.json`** (idempotent — 6 cases, matching spec Section 8.5). Parse the existing file as JSON, then:
   - **Case 1 — file doesn't exist:** write template `references/settings.json.snippet` verbatim (nothing to back up).
   - **Case 2 — no `hooks` key:** add the entire `hooks` object from snippet.
   - **Case 3 — `hooks` key exists, no `SessionStart`:** add `SessionStart` array from snippet.
   - **Case 4 — `SessionStart` exists, no matching `digest.sh` entry:** APPEND our entry to the array.
   - **Case 5 — `SessionStart` already contains exact `digest.sh` entry:** no-op (idempotent).
   - **Case 6 — conflict (same matcher, different command):** use `AskUserQuestion` to ask whether to (i) append (both hooks run), (ii) skip our entry, (iii) replace theirs. Default: append.
   - Apply Cases 2–6 identically for `PreCompact`. Note that an empty-string matcher (PreCompact's default) is a valid Case 6 trigger (same empty matcher, different command = conflict).
   - DO NOT add `Stop` automatically — leave for user to opt-in via example file.

### If user said NO to hooks

1. Still copy scripts to `.claude/hooks/` (so user can flip later). Chmod +x.
2. Write `references/settings.example.json` → `.claude/settings.example.json` verbatim.
3. Print one-line instruction:
   > "Para ativar os hooks depois: merge `.claude/settings.example.json` em `.claude/settings.json` ou rode `/living-context` de novo respondendo SIM em Q4."

## Phase 6 — Final seed + report

1. **Write the first changelog entry** to `context/changelog.md`:
   ```markdown
   ## YYYY-MM-DD — Vault inicializado
   ```
   If `VAULT_LANG = en`, use "Vault initialized" as the title instead. Replace `YYYY-MM-DD` with today's date (UTC). Complete the entry:
   ```markdown
   - **Tipo:** infra
   - **Arquivos do vault:** todos (criação inicial)
   - **Notas:** vault v2 criado via `/living-context`. Hooks: <ativos|inativos>. Domínios: <lista>.
   ```

2. **Print summary to user:**
   - List of files created (count + paths)
   - Hooks status (active / example-only)
   - 3 next-step suggestions:
     1. Commit changes: `git add context/ .claude/ CLAUDE.md && git commit -m "feat: initialize living-context vault"`
     2. Validate: `/context-status`
     3. Preencher TODOs em `context/tour.md`, `context/glossary.md`, `context/<domain>/overview.md`
   - Disclaimer: "Arquivos contêm placeholders TODO que esperam preenchimento manual — o vault não está completo até você preencher esses TODOs."

3. **Exit cleanly.** Do not re-run any phase.
