# Living-Context v2 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Reescrever o plugin Living-Context para v2.0.0 conforme spec aprovado em `docs/superpowers/specs/2026-05-18-living-context-v2-design.md`.

**Architecture:** Plugin Claude Code que produz três artefatos coordenados: (1) vault de documentação em `context/` com `activeContext.md` sempre-presente, ADRs numerados, runbooks, glossary, e domínios adaptativos; (2) contrato em `CLAUDE.md` + `.claude/instructions/*` com `@import` e tabela "o que mudou → atualizar onde"; (3) hooks fail-open opt-in em `.claude/hooks/*` (digest + stop) auto-wireados em `.claude/settings.json`.

**Tech Stack:** Markdown, Bash/POSIX shell, JSON, Claude Code skill framework (frontmatter `description:`, `paths:` rule frontmatter, `@import` syntax, `SessionStart` + `PreCompact` + `Stop` hooks).

**Spec reference:** `docs/superpowers/specs/2026-05-18-living-context-v2-design.md` — todas as decisões de design já estão lá. Este plano implementa essas decisões, não as revisita.

---

## Prerequisites

- Estar no diretório `/home/marcoslima/Documentos/projetos/Living-Context`
- Branch atual: `main` (ou worktree dedicada — recomendado para reescrita desta dimensão)
- Plugin instalado localmente para validação: `/plugin install ./` (Fase 5)

**Worktree (recomendado mas opcional):** se prefere isolar, rode:
```bash
git worktree add ../Living-Context-v2 -b v2-implementation
cd ../Living-Context-v2
```

---

## File Structure (mapping)

### Plumbing & metadata
- `Modify: .claude-plugin/plugin.json` — bump version 1.x → 2.0.0
- `Modify: commands/living-context.md` — refinar trigger phrases para v2
- `Modify: commands/update-context.md` — refinar trigger phrases para v2
- `Modify: commands/context-status.md` — refinar trigger phrases para v2

### Templates & references (em `skills/living-context/references/`)
- `Rewrite: skills/living-context/references/templates.md` — 12 templates de conteúdo markdown
- `Create: skills/living-context/references/hooks/digest.sh` — script literal de digest
- `Create: skills/living-context/references/hooks/stop.sh` — script literal de nag
- `Create: skills/living-context/references/settings.json.snippet` — bloco para merge
- `Create: skills/living-context/references/settings.example.json` — template comentado
- `Create: skills/living-context/references/instructions/context-living.md.template` — mapping table
- `Create: skills/living-context/references/instructions/entry-points.md.template` — "onde encontrar X"

### Skills (reescritas completas)
- `Rewrite: skills/living-context/SKILL.md` — 6 fases novas (descoberta + scaffold + seed + contrato + hooks + final)
- `Rewrite: skills/update-context/SKILL.md` — fluxo 7-step targeted update
- `Rewrite: skills/context-status/SKILL.md` — 10 checks de health

### Docs & legacy
- `Modify: prompt/living-context-prompt.md` — header de freeze v1 (não tocar no resto)
- `Rewrite: README.md` — v2 + seção "Migrando de v1"
- `Modify: CLAUDE.md` (deste repo) — atualizar estrutura + invariantes

### Validation (não modifica este repo)
- Dogfood — rodar `/living-context` neste plugin
- Cobaia 2 — projeto web fullstack externo
- Cobaia 3 — projeto monorepo externo
- (stretch) Cobaia 4 — projeto com CLAUDE.md conflitante

**Total:** 13 arquivos modificados/criados + 3 cobaias de validação.

---

## Phase 1: Plumbing & metadata

### Task 1: Version bump + command files

**Files:**
- Modify: `.claude-plugin/plugin.json` (single field: version)
- Modify: `commands/living-context.md`
- Modify: `commands/update-context.md`
- Modify: `commands/context-status.md`

**Spec reference:** Section 9.3 (inventário), Section 7 (triggers em SKILL.md frontmatter — comandos reflexam).

- [ ] **Step 1: Read current plugin.json**

Run: `cat .claude-plugin/plugin.json`
Expected: ver campo `"version"` em valor < 2.0.0.

- [ ] **Step 2: Bump version to 2.0.0**

Editar `.claude-plugin/plugin.json`, alterar somente o campo `version` para `"2.0.0"`. Não tocar em outros campos.

- [ ] **Step 3: Verify version field**

Run: `jq -r .version .claude-plugin/plugin.json`
Expected output: `2.0.0`

- [ ] **Step 4: Read current command files**

Run: `for f in commands/*.md; do echo "=== $f ==="; cat "$f"; done`

- [ ] **Step 5: Rewrite commands/living-context.md**

Substituir conteúdo por:
```markdown
---
description: Cria living context vault v2 para o projeto atual — vault de documentação ativa que Claude lê e atualiza durante as sessões
---

Crie um living context v2 completo para este projeto. Use a skill `living-context` (em `skills/living-context/SKILL.md`).

A skill irá:
1. Descobrir o tipo e os domínios do projeto, perguntar sobre instalação de hooks
2. Scaffoldar `context/` com `CONTEXT.md`, `activeContext.md`, `adrs/`, `runbooks/`, domínios adaptativos
3. Semear conteúdo discoverable (tour, glossary, overview por área)
4. Instalar contrato em `CLAUDE.md` + `.claude/instructions/`
5. (Opcional) Configurar hooks de injeção automática em `.claude/hooks/`
6. Produzir primeira entrada no changelog e relatar próximos passos
```

- [ ] **Step 6: Rewrite commands/update-context.md**

Substituir conteúdo por:
```markdown
---
description: Atualiza o living context vault após mudanças significativas no código (fluxo targeted, lê só os arquivos relevantes)
---

Atualize o living context vault deste projeto refletindo as mudanças recentes no código. Use a skill `update-context` (em `skills/update-context/SKILL.md`).

A skill irá:
1. Descobrir o delta via `git diff` desde o último changelog entry
2. Aplicar significance filter (descartar formatação, lockfiles, test-only)
3. Mapear cada diff significativo aos arquivos do vault via `.claude/instructions/context-living.md`
4. Ler APENAS os arquivos de vault relevantes (não tudo)
5. Propor diffs por arquivo do vault para sua confirmação
6. Aplicar updates + atualizar changelog + bump em `activeContext.md`; sugerir ADR se aplicável
7. Rodar mini-validate (subset de context-status) nos arquivos tocados
```

- [ ] **Step 7: Rewrite commands/context-status.md**

Substituir conteúdo por:
```markdown
---
description: Audita o living context vault (read-only) — detecta drift, refs quebradas, ADRs inválidos, runbooks órfãos, invariantes violados
---

Audite o estado do living context vault deste projeto. Use a skill `context-status` (em `skills/context-status/SKILL.md`).

A skill é read-only e produz um relatório estruturado com 10 checks:
- `activeContext.md` velho (>7 dias)
- Refs `path/file:line` quebradas
- Wikilinks com alvo ausente
- ADRs sem Status/Data
- ADRs superseded com cadeia quebrada
- Runbooks órfãos
- Arquivos de domínio órfãos
- Itens "em andamento" sem atividade
- Arquivos do vault >400 LOC (invariante violado)
- Identificadores no glossary sem ocorrência no código (drift)

A skill NÃO consserta — apenas reporta com severidade (🚨 broken / ⚠️ stale / ℹ️ informational).
```

- [ ] **Step 8: Verify all command files have description frontmatter**

Run: `for f in commands/*.md; do head -3 "$f" | grep -q "^description:" && echo "✓ $f" || echo "✗ $f"; done`
Expected: 3 linhas começando com `✓`.

- [ ] **Step 9: Commit**

```bash
git add .claude-plugin/plugin.json commands/
git commit -m "feat: bump to v2.0.0 and refresh command descriptions"
```

---

## Phase 2: Templates & references

### Task 2: Rewrite `references/templates.md` with 12 vault content templates

**Files:**
- Rewrite: `skills/living-context/references/templates.md`

**Spec reference:** Section 5 (estrutura), Section 6 (CLAUDE.md block), Section 9.1 (lista dos templates).

**Approach:** o arquivo todo é reescrito. Não é Edit incremental. Use Write.

- [ ] **Step 1: Read current templates.md**

Run: `wc -l skills/living-context/references/templates.md && head -20 skills/living-context/references/templates.md`
Expected: ~407 linhas, primeiras linhas mostram template do HOME.md (v1).

- [ ] **Step 2: Write new templates.md header + table-of-contents**

Conteúdo inicial:
````markdown
# Living-Context v2 — Templates

This file is the canonical source of templates the `living-context` skill writes into a project's vault. Each section below corresponds to a file the skill creates.

Templates are in English here for portability; the skill renders content in PT-BR by default (or EN if the user asks during Phase 1).

## Contents

1. `CONTEXT.md` — intent index ("Quero / Vou em" routing table)
2. `activeContext.md` — always-present current state (≤150 LOC)
3. `tour.md` — 1-page product + stack tour
4. `glossary.md` — PT-BR ↔ EN ↔ code-identifier bridge
5. `changelog.md` — dated chronological log
6. `adrs/README.md` — ADR index + template + status legend
7. `adrs/NNNN-<slug>.md` — single ADR template
8. `runbooks/README.md` + example runbook
9. `<domain>/overview.md` + `modules.md` + `environment.md` + `quality.md`
10. `diagrams/system-overview.md` — mermaid skeleton
11. `CLAUDE.md` Living Context block (HTML-delimited)
12. `.claude/rules/<area>/<topic>.md` — area rule with `paths:` frontmatter

---
````

- [ ] **Step 3: Write template 1 — `CONTEXT.md`**

Append:
````markdown
## 1. `CONTEXT.md` template

```markdown
# Context Index

> Índice de roteamento do vault — para Claude e para humanos. Sempre comece por
> `activeContext.md`, depois consulte esta tabela para identificar arquivos
> relevantes à sua tarefa.

> _Última revisão: YYYY-MM-DD_

## Quero... / Vou em...

| Quero...                              | Vou em                                                    |
|---------------------------------------|-----------------------------------------------------------|
| Entender o produto rapidamente        | [tour.md](tour.md)                                        |
| Saber o que está em curso agora       | [activeContext.md](activeContext.md)                      |
| Adicionar uma feature em <ÁREA>       | [runbooks/add-feature.md](runbooks/add-feature.md)        |
| Subir o projeto localmente            | [runbooks/run-locally.md](runbooks/run-locally.md)        |
| Migrar schema do banco                | [adrs/](adrs/) + [<DOMAIN>/environment.md](<DOMAIN>/environment.md) |
| Saber por que decidimos X             | [adrs/](adrs/) (grep pelo tópico)                         |
| Traduzir um termo PT ↔ EN ↔ código    | [glossary.md](glossary.md)                                |

## Estrutura do vault

```
context/
├── CONTEXT.md          ← você está aqui
├── activeContext.md
├── tour.md
├── glossary.md
├── changelog.md
├── adrs/
│   ├── README.md
│   └── NNNN-<slug>.md
├── runbooks/
│   ├── README.md
│   └── *.md
├── <DOMAIN>/
│   ├── overview.md
│   ├── modules.md
│   ├── environment.md
│   └── quality.md
└── diagrams/
    └── *.md
```

## Invariantes do vault

1. **≤400 LOC por arquivo** — particione se passar
2. **Não copie código** — use refs `path/file.ts:42`
3. **Uma decisão por ADR** — superseded vira stub redirecionador
4. **Atualize JUNTO com a mudança** — não "amanhã"
5. **Wikilinks/refs precisam estar vivos** — `/context-status` valida
```
````

- [ ] **Step 4: Write template 2 — `activeContext.md`**

Append:
````markdown
## 2. `activeContext.md` template

```markdown
# Active Context

> O que está em curso AGORA. Sempre lido primeiro pelo Claude.
> Máximo ~150 linhas. Itens >7 dias migram para changelog ou viram ADR.

> _Última revisão: YYYY-MM-DD_

## Em foco agora

- [ ] <Item 1 — descrição curta, link para issue/PR se aplicável>
- [ ] <Item 2>
- [ ] <Item 3>

## Decisões recentes (últimos 7 dias)

| Data | Decisão | Status | Próximo passo |
|------|---------|--------|---------------|
| YYYY-MM-DD | <descrição> | 🟡 pendente / 🟢 aplicada / 🔄 revisitar | <ação> |

## Gotchas vivos

> Workarounds que ainda mordem; pegadinhas em mudanças similares.

- **<gotcha 1>** — `path/file.ts:NN` — <explicação curta>
- **<gotcha 2>** — <explicação>

## Próximas etapas

1. <Prioridade alta>
2. <Prioridade média>
3. <Backlog imediato>
```
````

- [ ] **Step 5: Write template 3 — `tour.md`**

Append:
````markdown
## 3. `tour.md` template

```markdown
# Project Tour

> 1 página. Para alguém que abriu o repo pela primeira vez.
> Stack, propósito, onde rodar, onde tocar.

> _Última revisão: YYYY-MM-DD_

## O que é

<2-3 frases descrevendo o produto/projeto, o problema que resolve, e o público-alvo.>

## Stack

| Camada | Tecnologia | Versão | Por quê |
|--------|------------|--------|---------|
| Linguagem | <ex: TypeScript> | <5.x> | <razão curta> |
| Framework | <ex: Next.js> | <14.x> | <razão> |
| Banco | <ex: Postgres> | <16> | <razão> |
| Deploy | <ex: Vercel> | — | <razão> |

## Onboarding em 5 minutos

1. `git clone ...`
2. `<comando para instalar deps>`
3. `<comando para .env de exemplo>`
4. `<comando para rodar localmente>`
5. Abra `<URL>` — você deve ver `<o quê>`.

## Pontos de entrada no código

| Quer mexer em...        | Comece por      |
|-------------------------|-----------------|
| Rotas HTTP              | `<path>`        |
| Modelo de dados         | `<path>`        |
| UI / componentes        | `<path>`        |
| Configuração            | `<path>`        |
```
````

- [ ] **Step 6: Write template 4 — `glossary.md`**

Append:
````markdown
## 4. `glossary.md` template

```markdown
# Glossary

> Ponte entre termos PT-BR (UI/negócio), EN (código/docs internacionais)
> e identificadores efetivos no código. Atualize a cada renomeação relevante.

> _Última revisão: YYYY-MM-DD_

| PT-BR              | EN                | Identifier no código     | Definição                                  |
|--------------------|-------------------|--------------------------|--------------------------------------------|
| <termo>            | <term>            | `class/var/route`        | <1-2 frases>                               |
| <termo>            | <term>            | `<path/file.ts:NN>`      | <definição>                                |

## Convenções de nomenclatura

- <Convenção 1, ex: "rotas REST em kebab-case, controllers em PascalCase">
- <Convenção 2>

## Anti-glossário (termos a evitar)

| Termo proibido | Use ao invés | Por quê |
|----------------|--------------|---------|
| <termo>        | <substituto> | <razão> |
```
````

- [ ] **Step 7: Write template 5 — `changelog.md`**

Append:
````markdown
## 5. `changelog.md` template

```markdown
# Changelog

> Log cronológico do vault. Cada entry referencia: data, tipo, arquivos
> tocados (vault e/ou código), e ADR se for o caso.
>
> Tipos: feat | fix | refactor | infra | docs | decision | gotcha

## YYYY-MM-DD — <título curto>

- **Tipo:** <feat | fix | refactor | infra | docs | decision | gotcha>
- **Arquivos do vault:** <lista>
- **Código tocado:** <ex: `src/api/auth.ts:42-58`>
- **ADR:** [[adrs/000N-<slug>]] (se aplicável)
- **Notas:** <texto curto>

---

## YYYY-MM-DD — Vault inicializado

- **Tipo:** infra
- **Arquivos do vault:** todos (criação inicial)
- **Notas:** vault v2 criado via `/living-context`.
```
````

- [ ] **Step 8: Write template 6 — `adrs/README.md`**

Append:
````markdown
## 6. `adrs/README.md` template

```markdown
# Architecture Decision Records

> Uma decisão por arquivo. Numeração sequencial. Status via emoji.

## Legenda de status

- 🟢 **Active** — decisão em vigor
- 🟡 **Partial** — aplicada parcialmente, ver "Próximos passos"
- 🔄 **Superseded by NNNN** — substituída por outra ADR
- ⏸️ **Archived** — não mais relevante (sem substituta)

## Template para nova ADR

```markdown
# ADR NNNN — <Título sucinto>

- **Status:** 🟡 Partial
- **Data:** YYYY-MM-DD
- **Tags:** <auth, schema, deploy, ...>

## Contexto

<2-4 parágrafos: o problema que motivou a decisão, restrições, premissas.>

## Decisão

<O que decidimos fazer, em uma frase principal + parágrafos de detalhe.>

## Alternativas consideradas

- **<Alternativa 1>** — <por que foi descartada>
- **<Alternativa 2>** — <por que foi descartada>

## Consequências

**Positivas:**
- <consequência>

**Negativas / riscos aceitos:**
- <consequência>

**Próximos passos (se status ≠ Active):**
- <ação>
```

## ADRs existentes

| NNNN | Título | Status | Data | Tags |
|------|--------|--------|------|------|
| 0001 | <título> | 🟢 | YYYY-MM-DD | <tags> |
```
````

- [ ] **Step 9: Write template 7 — `adrs/NNNN-<slug>.md`**

Append:
````markdown
## 7. `adrs/NNNN-<slug>.md` template

```markdown
# ADR NNNN — <Título sucinto>

- **Status:** 🟡 Partial
- **Data:** YYYY-MM-DD
- **Tags:** <auth, schema, deploy, ...>

## Contexto

<O problema que motivou a decisão. Restrições. Premissas. Stakeholders.>

## Decisão

<Decisão principal em 1 frase, depois detalhes.>

## Alternativas consideradas

- **<Alternativa 1>** — <descrição curta> — _Descartada porque: <razão>._
- **<Alternativa 2>** — <descrição curta> — _Descartada porque: <razão>._

## Consequências

**Positivas:**
- <impacto positivo>

**Negativas / riscos aceitos:**
- <impacto negativo>

**Próximos passos (se aplicável):**
- <ação concreta>

## Referências

- Código relevante: `<path/file.ts:NN>`
- ADRs relacionados: [[NNNN-<slug>]]
- Discussão externa: <link, se houver>
```
````

- [ ] **Step 10: Write template 8 — `runbooks/README.md` + example**

Append:
````markdown
## 8. `runbooks/README.md` + example

`runbooks/README.md`:

```markdown
# Runbooks

> Procedimentos passo-a-passo. Um runbook = um objetivo executável.
> Diferença vs. ADR: runbook é "como fazer", ADR é "por que escolhemos".

## Lista de runbooks

| Runbook | Quando usar |
|---------|-------------|
| [add-feature.md](add-feature.md) | Adicionar uma feature nova end-to-end |
| [deploy.md](deploy.md) | Deploy para produção (quando criado) |
| [rollback.md](rollback.md) | Reverter um deploy (quando criado) |
| [run-locally.md](run-locally.md) | Subir o projeto na máquina local |
```

`runbooks/add-feature.md` (exemplo):

```markdown
# Runbook — Adicionar feature nova

> Procedimento end-to-end para uma feature que toca backend + frontend.
> Ajuste conforme o tipo de projeto.

> _Última revisão: YYYY-MM-DD_

## Pré-requisitos

- Branch criada a partir de `main` atualizada
- Issue/spec definindo o escopo

## Passos

1. **Defina o contrato.** Atualize `<DOMAIN>/modules.md` com o novo endpoint/comando/evento.
2. **Crie ADR** se a feature introduz padrão arquitetural novo.
3. **Implemente backend** seguindo regras em `.claude/rules/backend/`.
4. **Implemente frontend** seguindo regras em `.claude/rules/frontend/`.
5. **Atualize `glossary.md`** com novos identificadores.
6. **Atualize `activeContext.md`** marcando a feature como "em foco".
7. **Adicione entrada em `changelog.md`** com tipo `feat`.
8. **Rode `/context-status`** para validar invariantes.

## Pontos de atenção

- <gotcha conhecido 1>
- <gotcha conhecido 2>
```
````

- [ ] **Step 11: Write template 9 — `<domain>/*.md` (4 sub-templates)**

Append:
````markdown
## 9. `<domain>/*.md` templates

`<domain>/overview.md`:

```markdown
# <Domain> — Overview

> Visão geral do domínio. Para alguém que nunca tocou aqui.

> _Última revisão: YYYY-MM-DD_

## Propósito

<2-3 frases: o que este domínio cobre, o que NÃO cobre.>

## Boundaries

- **Pertence ao domínio:** <responsabilidades>
- **Fora do escopo:** <o que é de outro domínio>

## Mapa rápido

| Conceito | Onde mora | Doc |
|----------|-----------|-----|
| <conceito> | `<path>` | [modules.md](modules.md) |
```

`<domain>/modules.md`:

```markdown
# <Domain> — Modules

> Lista os módulos/serviços/componentes do domínio com responsabilidades e interfaces.

> _Última revisão: YYYY-MM-DD_

## Módulos

### `<module-name>`

- **Path:** `<path/file.ts>`
- **Responsabilidade:** <1 frase>
- **Interfaces públicas:** `<funções/classes/rotas exportadas>`
- **Depende de:** <outros módulos>
```

`<domain>/environment.md`:

```markdown
# <Domain> — Environment

> Setup do domínio: env vars, comandos, infraestrutura local.

> _Última revisão: YYYY-MM-DD_

## Variáveis de ambiente

| Var | Obrigatória? | Default | Descrição |
|-----|--------------|---------|-----------|
| `VAR_NAME` | sim/não | <valor> | <descrição> |

## Comandos úteis

| Objetivo | Comando |
|----------|---------|
| Rodar testes | `<comando>` |
| Rodar em watch | `<comando>` |
| Build de prod | `<comando>` |

## Dependências externas

- <serviço, ex: Redis para cache>
```

`<domain>/quality.md`:

```markdown
# <Domain> — Quality

> Padrões de qualidade específicos deste domínio: testes, lint, métricas.

> _Última revisão: YYYY-MM-DD_

## Testes

- **Strategy:** <ex: integration por rota, unit em domain layer>
- **Coverage alvo:** <%>
- **Como rodar:** `<comando>`

## Lint / Format

- **Tools:** <ex: ESLint + Prettier>
- **Comandos:** `<comando>`

## Métricas de prod

- <métrica, onde monitorar>
```
````

- [ ] **Step 12: Write template 10 — `diagrams/system-overview.md`**

Append:
````markdown
## 10. `diagrams/system-overview.md` template

```markdown
# System Overview

> Diagrama em mermaid do fluxo macro do sistema.

> _Última revisão: YYYY-MM-DD_

\`\`\`mermaid
flowchart LR
    User[User] -->|HTTPS| API[API Layer]
    API -->|reads/writes| DB[(Database)]
    API -->|publishes| Queue[Event Queue]
    Queue -->|consumes| Worker[Worker]
    Worker -->|reads/writes| DB
\`\`\`

## Componentes principais

| Componente | Responsabilidade | Doc |
|------------|------------------|-----|
| API Layer | <responsabilidade> | [<DOMAIN>/modules.md](<DOMAIN>/modules.md) |
| Database | <responsabilidade> | [<DOMAIN>/environment.md](<DOMAIN>/environment.md) |
| Worker | <responsabilidade> | [<DOMAIN>/modules.md](<DOMAIN>/modules.md) |
```
````

- [ ] **Step 13: Write template 11 — `CLAUDE.md` Living Context block**

Append (este é o template do bloco a ser inserido no `CLAUDE.md` do projeto-alvo):
````markdown
## 11. `CLAUDE.md` Living Context block

The skill writes this block between HTML markers so it can be re-located and replaced idempotently:

```markdown
<!-- BEGIN: Living Context (managed by /living-context plugin v2) -->
## Living Context

A pasta `context/` é o **segundo cérebro** do projeto — uma extensão viva
deste CLAUDE.md. Você (AI) sabe MENOS sobre este projeto sem ela do que com.

### Antes de iniciar qualquer alteração não-trivial

1. **Leia `context/activeContext.md`** — SEMPRE. É o estado atual.
2. **Consulte `context/CONTEXT.md`** — tabela "Quero / Vou em" — para
   identificar os arquivos do vault relevantes à tarefa.
3. **Use a Tabela de Roteiro** abaixo se a tarefa casar com um dos tipos.

### Após qualquer alteração significativa

1. **Consulte `@.claude/instructions/context-living.md`** — lookup
   "o que mudou → atualizar onde". Não raciocine; consulte.
2. **Atualize `context/activeContext.md`** com o foco/decisão/gotcha.
3. **Crie ADR** em `context/adrs/NNNN-<slug>.md` se foi decisão arquitetural.
4. **Adicione entrada** em `context/changelog.md` (data, tipo, link).
5. **Evicte** itens >7 dias de `activeContext.md` para o changelog.

### Significance filter

**Atualize o vault quando:**
- Arquivo novo, deletado, ou movido
- Mudança em signature pública (export, interface, rota)
- Mudança em schema (DB, API contract, evento)
- Decisão arquitetural ou de stack
- Bug que revelou gotcha não-documentado
- Renomeação de identificador relevante (glossary)

**NÃO atualize o vault para:**
- Formatação, lint, rename interno sem export
- Testes sem mudar lógica
- Lockfile, bump de dep sem breaking
- Comentários, typos

### Regras inegociáveis do vault

1. **≤400 LOC por arquivo.** Passou? Particione.
2. **Não copie código.** Use refs `path/file.ts:42`.
3. **Uma decisão por ADR.** ADR superseded vira stub redirecionador.
4. **Atualize JUNTO com a mudança, não depois.** "Vou atualizar amanhã"
   é o que faz o vault virar mentira.
5. **Refs/wikilinks precisam estar vivas.** `/context-status` valida.

### Tabela de Roteiro (ordem de leitura por tipo de tarefa)

| Tarefa                          | Leia nesta ordem                                                                |
|---------------------------------|---------------------------------------------------------------------------------|
| Bug fix em <área>               | activeContext → runbooks/troubleshoot.md → <área>/overview.md → adrs/ (grep)    |
| Nova feature                    | activeContext → runbooks/add-feature.md → <área-alvo>/modules.md                |
| Refactor estrutural             | activeContext → adrs/ (todos ativos da área) → <área>/overview.md → glossary.md |
| Migração de schema              | activeContext → adrs/ → <área>/environment.md → glossary.md                     |
| Deploy / rollback               | runbooks/deploy.md OU runbooks/rollback.md → activeContext                      |
| Onboarding ("o que é isso?")    | tour.md → CONTEXT.md → activeContext                                            |
| Decisão arquitetural nova       | adrs/README.md (template) → activeContext (registrar) → criar 000N-<slug>.md    |
| Renomear identificador público  | glossary.md → grep refs no vault → atualizar refs path:line                     |

### Imports

@.claude/instructions/context-living.md
@.claude/instructions/entry-points.md

<!-- END: Living Context -->
```
````

- [ ] **Step 14: Write template 12 — `.claude/rules/<area>/<topic>.md`**

Append:
````markdown
## 12. `.claude/rules/<area>/<topic>.md` template

Rule files use frontmatter `paths:` so Claude Code auto-loads them when editing matching files. The skill creates 1 concrete file per detected domain, with heuristic seed content.

```markdown
---
paths:
  - "<glob 1, ex: src/backend/**/*.ts>"
  - "<glob 2, ex: backend/**/*.controller.ts>"
description: <Convenções de uma frase>
---

# Rules — <Area> / <Topic>

> Auto-load quando Claude edita arquivos casando os patterns acima.

## Convenções

- <Convenção 1 — específica do domínio>
- <Convenção 2>

## Anti-patterns

- <O que NÃO fazer, com motivo>

## Refs no código

- Boa implementação: `<path/file.ts:NN>`
- Anti-pattern (histórico): `<path/file.ts:NN>` (NÃO copie esse estilo)
```

### Seeds heurísticos por stack detectada

- **NestJS detectado** → seed regras para: controllers usam `@Controller`, DTOs via `class-validator`, services injetados via `@Injectable`, exceptions via filters
- **Next.js App Router detectado** → seed regras para: Server Components default, Client Components com `"use client"` no topo, Server Actions em arquivos `actions.ts`
- **Prisma detectado** → seed regras para: queries em service layer, nunca em controller, migrations sempre via `prisma migrate dev` em local
- **Stack desconhecida** → seed genérico apenas com cabeçalhos vazios
````

- [ ] **Step 15: Verify file structure**

Run: `grep -c "^## [0-9]\+\." skills/living-context/references/templates.md`
Expected: `12` (uma seção por template, numeradas 1-12).

Run: `wc -l skills/living-context/references/templates.md`
Expected: entre 400 e 700 linhas (rough order of magnitude).

- [ ] **Step 16: Commit**

```bash
git add skills/living-context/references/templates.md
git commit -m "feat(templates): rewrite templates.md with 12 v2 vault content templates"
```

---

### Task 3: Create hook scripts (`digest.sh`, `stop.sh`)

**Files:**
- Create: `skills/living-context/references/hooks/digest.sh`
- Create: `skills/living-context/references/hooks/stop.sh`

**Spec reference:** Section 8.1, 8.2.

- [ ] **Step 1: Create hooks directory**

Run: `mkdir -p skills/living-context/references/hooks`

- [ ] **Step 2: Create `digest.sh` with literal content**

Write file `skills/living-context/references/hooks/digest.sh`:
```bash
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
```

- [ ] **Step 3: Make `digest.sh` executable**

Run: `chmod +x skills/living-context/references/hooks/digest.sh`

- [ ] **Step 4: Create `stop.sh` with literal content**

Write file `skills/living-context/references/hooks/stop.sh`:
```bash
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
```

- [ ] **Step 5: Make `stop.sh` executable**

Run: `chmod +x skills/living-context/references/hooks/stop.sh`

- [ ] **Step 6: Verify scripts pass shellcheck (if installed)**

Run: `which shellcheck && shellcheck skills/living-context/references/hooks/*.sh || echo "shellcheck not installed, skipping"`
Expected: no errors. If shellcheck not installed, manual review.

- [ ] **Step 7: Verify fail-open contract**

Run: `LIVING_CONTEXT_VAULT=/nonexistent skills/living-context/references/hooks/digest.sh; echo "exit=$?"`
Expected: `exit=0` (script runs without error even with bogus vault path).

Run: `LIVING_CONTEXT_DISABLE=1 skills/living-context/references/hooks/digest.sh; echo "exit=$?"`
Expected: `exit=0` with empty stdout (disable env var honored).

- [ ] **Step 8: Commit**

```bash
git add skills/living-context/references/hooks/
git commit -m "feat(hooks): add digest.sh and stop.sh (fail-open, env-respecting)"
```

---

### Task 4: Create settings JSON templates

**Files:**
- Create: `skills/living-context/references/settings.json.snippet`
- Create: `skills/living-context/references/settings.example.json`

**Spec reference:** Section 8.4, 8.5.

- [ ] **Step 1: Create `settings.json.snippet` (for merge in opt-in path)**

Write file `skills/living-context/references/settings.json.snippet`:
```json
{
  "hooks": {
    "SessionStart": [
      {
        "matcher": "startup|resume|compact",
        "hooks": [
          { "type": "command", "command": ".claude/hooks/digest.sh" }
        ]
      }
    ],
    "PreCompact": [
      {
        "matcher": "",
        "hooks": [
          { "type": "command", "command": ".claude/hooks/digest.sh" }
        ]
      }
    ]
  }
}
```

- [ ] **Step 2: Validate JSON**

Run: `jq . skills/living-context/references/settings.json.snippet`
Expected: pretty-printed valid JSON.

- [ ] **Step 3: Create `settings.example.json` (for opt-out path)**

Write file `skills/living-context/references/settings.example.json`:
```json
{
  "_comment_1": "Living Context hooks — opt-in.",
  "_comment_2": "Para ativar: merge este arquivo em .claude/settings.json,",
  "_comment_3": "ou rode /living-context novamente respondendo SIM aos hooks.",
  "hooks": {
    "SessionStart": [
      {
        "matcher": "startup|resume|compact",
        "hooks": [
          { "type": "command", "command": ".claude/hooks/digest.sh" }
        ]
      }
    ],
    "_comment_PreCompact": "Sobrevive à compactação automática. Recomendado.",
    "PreCompact": [
      {
        "matcher": "",
        "hooks": [
          { "type": "command", "command": ".claude/hooks/digest.sh" }
        ]
      }
    ],
    "_comment_Stop": "Nag opcional ao fim da sessão. Descomente para ativar.",
    "_Stop": [
      {
        "matcher": "",
        "hooks": [
          { "type": "command", "command": ".claude/hooks/stop.sh" }
        ]
      }
    ]
  }
}
```

- [ ] **Step 4: Validate JSON**

Run: `jq . skills/living-context/references/settings.example.json`
Expected: pretty-printed valid JSON.

- [ ] **Step 5: Commit**

```bash
git add skills/living-context/references/settings.json.snippet skills/living-context/references/settings.example.json
git commit -m "feat(hooks): add settings.json templates (snippet for merge + example for opt-out)"
```

---

### Task 5: Create `.claude/instructions/*.md.template` files

**Files:**
- Create: `skills/living-context/references/instructions/context-living.md.template`
- Create: `skills/living-context/references/instructions/entry-points.md.template`

**Spec reference:** Section 5 (estrutura), Section 6 (mapping table example), Section 9.1.

- [ ] **Step 1: Create instructions directory**

Run: `mkdir -p skills/living-context/references/instructions`

- [ ] **Step 2: Write `context-living.md.template`**

Write file `skills/living-context/references/instructions/context-living.md.template`:
```markdown
# Context Living — Update Mapping

> **Não raciocine; consulte.** Tabela canônica de "o que mudou no código →
> atualizar onde no vault". Importada via `@import` em `CLAUDE.md`.
>
> A skill `/living-context` adapta esta tabela ao tipo de projeto detectado
> na Fase 1. Edite manualmente se sua estrutura desviar.

## Tabela de mapping

| Tipo de mudança no código                       | Atualizar no vault                                                       |
|-------------------------------------------------|--------------------------------------------------------------------------|
| Nova rota HTTP / endpoint / RPC                 | `<DOMAIN>/modules.md` + `.claude/instructions/entry-points.md`           |
| Mudança de signature pública (export, interface)| `<DOMAIN>/modules.md` + `glossary.md` (se nome mudou)                    |
| Migração de schema DB                           | criar ADR + `<DOMAIN>/environment.md` + `glossary.md` (se renomeou)      |
| Novo modelo / entidade de domínio               | `<DOMAIN>/overview.md` + `glossary.md`                                   |
| Novo feature flag                               | `activeContext.md` + ADR (se decisão arquitetural)                       |
| Mudança em variável de ambiente                 | `<DOMAIN>/environment.md`                                                |
| Decisão arquitetural (qualquer)                 | criar `adrs/NNNN-<slug>.md` + `activeContext.md` (registrar)             |
| Troca de lib core (ex: ORM, framework, runtime) | criar ADR + atualizar `tour.md` (stack table)                            |
| Renomeação de identificador público             | `glossary.md` + grep no vault e atualizar refs `path:line`               |
| Bug que revelou gotcha não documentado          | `activeContext.md` (seção "Gotchas vivos") + entry no changelog          |
| Mudança em comando de build / deploy            | `runbooks/deploy.md` + `<DOMAIN>/environment.md`                         |
| Mudança em estrutura de testes                  | `<DOMAIN>/quality.md`                                                    |
| Novo subdomínio / módulo cross-cutting          | criar `<NEW-DOMAIN>/overview.md` + atualizar `CONTEXT.md` (tree + table) |
| Workaround temporário (TODO/FIXME com prazo)    | `activeContext.md` (seção "Gotchas vivos") com data esperada de remoção  |
| Promoção de gotcha para padrão estabelecido     | criar ADR + remover de `activeContext.md`                                |

## Regra de ouro

**Atualize JUNTO com a mudança de código, não depois.** O hábito "vou atualizar amanhã" é o que faz o vault virar mentira gradualmente.

## Quando NÃO atualizar

- Formatação, lint, rename interno sem export
- Testes sem mudar lógica de produção
- Bump de lockfile sem breaking change
- Comentários, typos, ajustes cosméticos
```

- [ ] **Step 3: Write `entry-points.md.template`**

Write file `skills/living-context/references/instructions/entry-points.md.template`:
```markdown
# Entry Points — onde encontrar X no código

> **Mapa "responsabilidade → arquivo/módulo".** Importado via `@import` em
> `CLAUDE.md`. Difere de `CONTEXT.md`: lá é "qual arquivo do vault ler",
> aqui é "qual arquivo do CÓDIGO tocar".

> _A skill `/living-context` semeia esta tabela com base nos domínios
> detectados na Fase 1. Edite manualmente conforme o projeto evolui._

## <Domain 1>

| Responsabilidade                  | Arquivo / módulo                  |
|-----------------------------------|-----------------------------------|
| Roteamento HTTP                   | `<path>`                          |
| Autenticação / autorização        | `<path>`                          |
| Modelo de dados                   | `<path>`                          |
| Acesso ao banco                   | `<path>`                          |
| Lógica de domínio                 | `<path>`                          |
| Erros / exceptions                | `<path>`                          |
| Logging / observabilidade         | `<path>`                          |

## <Domain 2>

| Responsabilidade                  | Arquivo / módulo                  |
|-----------------------------------|-----------------------------------|
| <responsabilidade>                | `<path>`                          |

## Infraestrutura / Config

| Coisa                             | Arquivo                           |
|-----------------------------------|-----------------------------------|
| Env vars / .env de exemplo        | `<path>`                          |
| Build config                      | `<path>`                          |
| CI/CD                             | `<path>`                          |
| Deploy scripts                    | `<path>`                          |
| Migrations DB                     | `<path>`                          |

## Quando atualizar este arquivo

- Movi um arquivo "ponto de entrada" para outro lugar
- Adicionei nova responsabilidade que merece linha na tabela
- Removi responsabilidade obsoleta
```

- [ ] **Step 4: Verify both files exist and have expected structure**

Run: `ls -la skills/living-context/references/instructions/ && head -5 skills/living-context/references/instructions/*.template`
Expected: 2 arquivos, cada um começa com `# `.

- [ ] **Step 5: Commit**

```bash
git add skills/living-context/references/instructions/
git commit -m "feat(instructions): add context-living.md and entry-points.md templates"
```

---

## Phase 3: Skill rewrites

### Task 6: Rewrite `skills/living-context/SKILL.md` (6 phases)

**Files:**
- Rewrite: `skills/living-context/SKILL.md`

**Spec reference:** Section 7.1 (6 phases), Section 4 (3 artifacts), Section 9.1 (templates inventory).

**Approach:** complete rewrite. Use Write tool. Target: <500 lines per Anthropic guidance.

- [ ] **Step 1: Read current SKILL.md to preserve any non-spec content**

Run: `cat skills/living-context/SKILL.md`
Identify: trigger phrases pattern, frontmatter format, any links to references that v2 must preserve.

- [ ] **Step 2: Write new frontmatter + intro**

Begin file with:
```markdown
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
```

- [ ] **Step 3: Write Phase 1 (Discovery + decisions)**

Append:
```markdown
## Phase 1 — Discovery + decisions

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

   **Q2 — Domínios principais.** Based on detected folders (e.g., `backend/`, `frontend/`, `mobile/`). Allow multiSelect. Suggest 2-4 domains. Fallback to project-type defaults from spec Section 5.

   **Q3 — Idioma do vault.** Two options: "PT-BR (default)" and "English". No detection — ask explicitly.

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
   - List of files about to be created (use the inventory from spec Section 9.3 / templates.md numbering)
   - Ask: "Confirma? [s/n]"

6. **Stop if user says no.** Offer to re-run with different decisions.
```

- [ ] **Step 4: Write Phase 2 (Scaffold)**

Append:
```markdown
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

2. **Create empty placeholder files** with section headers only:
   - `context/CONTEXT.md` — title + empty "Quero / Vou em" table
   - `context/activeContext.md` — 4 section headers
   - `context/tour.md` — title + empty stack table
   - `context/glossary.md` — title + empty 4-col table
   - `context/changelog.md` — title only
   - `context/adrs/README.md` — title + status legend + empty ADR index
   - `context/runbooks/README.md` — title + empty runbook table
   - `context/diagrams/system-overview.md` — mermaid skeleton
   - For each domain: `context/<domain>/{overview,modules,environment,quality}.md`

3. **Verify directory tree** matches the structure in spec Section 5. Use `find context/ -type f | sort`.
```

- [ ] **Step 5: Write Phase 3 (Seed content)**

Append:
```markdown
## Phase 3 — Seed content

Read `references/templates.md` for exact format strings. For each file, replace placeholders with detected/derived content.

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

6. **`runbooks/README.md`** — list any runbook stubs created (initially just `add-feature.md` from template 8).

7. **`adrs/README.md`** — empty ADR index table (or with 0001 if seeded in step 4).
```

- [ ] **Step 6: Write Phase 4 (Contract)**

Append:
```markdown
## Phase 4 — Contract installation

Install the contract in CLAUDE.md and in `.claude/instructions/`.

1. **Insert Living Context block in CLAUDE.md:**
   - If `CLAUDE.md` doesn't exist: create with header `# CLAUDE.md\n\nThis file provides guidance to Claude Code when working with this project.\n\n` + the Living Context block (template 11 from references/templates.md).
   - If `CLAUDE.md` exists without the `<!-- BEGIN: Living Context -->` marker: read the file, locate position after `## Project Overview` heading (or end of frontmatter, or top of file if neither exists), insert block.
   - If marker exists: replace content between markers (idempotent update path — relevant for `/update-context` later, but living-context's Guard should have already refused).

2. **Create `.claude/instructions/context-living.md`** from template at `references/instructions/context-living.md.template`. Adapt the table to the project type:
   - For Web fullstack: include rows for "Nova rota HTTP", "Nova página", "Componente compartilhado novo"
   - For Backend API: include rows for "Nova rota HTTP", "Migração de schema DB", "Novo evento publicado"
   - For Mobile: include rows for "Nova tela", "Novo navigation flow", "Novo handler de push notification"
   - For CLI/Lib: include rows for "Novo comando", "Mudança em API pública (export)", "Novo flag/option"
   - Always include the universal rows (decisões, gotchas, etc.).

3. **Create `.claude/instructions/entry-points.md`** from template. Pre-fill the domain tables with detected file paths (use Phase 1's heuristic results).

4. **Create one concrete rule file per domain** in `.claude/rules/<domain>/`. Naming: `<domain>/<topic>.md` where topic is one of: `conventions.md`, `architecture.md`, `state.md`, etc. — choose based on stack heuristic. Seed content:
   - **NestJS detected** → `.claude/rules/<backend-domain>/nestjs-conventions.md` with `paths: ["**/*.controller.ts", "**/*.service.ts", "**/*.module.ts"]` and rule body covering DTOs, validation, exception filters.
   - **Next.js App Router detected** → `.claude/rules/<frontend-domain>/nextjs-app-router.md` with `paths: ["app/**/*.tsx", "app/**/*.ts"]` and rule body covering Server vs Client components, Server Actions.
   - **Prisma detected** → `.claude/rules/<backend-domain>/prisma-conventions.md` with `paths: ["**/*.ts"]` (narrow if possible) and rule body covering query placement, migration workflow.
   - **Unknown stack** → `.claude/rules/<domain>/conventions.md` with `paths:` covering main source dirs and empty body (user fills).
```

- [ ] **Step 7: Write Phase 5 (Hooks - conditional)**

Append:
```markdown
## Phase 5 — Hooks (conditional on Q4 answer)

### If user said YES to hooks

1. **Copy hook scripts:**
   - Copy `references/hooks/digest.sh` → `.claude/hooks/digest.sh`
   - Copy `references/hooks/stop.sh` → `.claude/hooks/stop.sh`
   - Run `chmod +x .claude/hooks/*.sh`

2. **Merge into `.claude/settings.json`:**
   - If file doesn't exist: write template `references/settings.json.snippet` verbatim.
   - If file exists, parse as JSON. Check for `hooks` key:
     - **Case A — no `hooks` key:** add the entire `hooks` object from snippet.
     - **Case B — `hooks` key exists, no `SessionStart`:** add `SessionStart` array from snippet.
     - **Case C — `SessionStart` exists, no matching `digest.sh` entry:** APPEND our entry to the array.
     - **Case D — `SessionStart` already contains exact `digest.sh` entry:** no-op (idempotent).
     - **Case E — conflict (same matcher, different command):** use `AskUserQuestion` to ask whether to (i) append (both hooks run), (ii) skip our entry, (iii) replace theirs. Default: append.
   - Repeat for `PreCompact`.
   - DO NOT add `Stop` automatically — leave for user to opt-in via example file.

3. **Backup before mutating settings.json:** before any in-memory mutation, copy existing `.claude/settings.json` to `.claude/settings.json.bak`. Restore if any error occurs.

### If user said NO to hooks

1. Still copy scripts to `.claude/hooks/` (so user can flip later). Chmod +x.
2. Write `references/settings.example.json` → `.claude/settings.example.json` verbatim.
3. Print one-line instruction:
   > "Para ativar os hooks depois: merge `.claude/settings.example.json` em `.claude/settings.json` ou rode `/living-context` de novo respondendo SIM em Q4."
```

- [ ] **Step 8: Write Phase 6 (Seed final)**

Append:
```markdown
## Phase 6 — Final seed + report

1. **Append first changelog entry** to `context/changelog.md`:
   ```markdown
   ## YYYY-MM-DD — Vault inicializado

   - **Tipo:** infra
   - **Arquivos do vault:** todos (criação inicial)
   - **Notas:** vault v2 criado via `/living-context`. Hooks: <ativos|inativos>. Domínios: <lista>.
   ```
   Replace `YYYY-MM-DD` with today's date (UTC).

2. **Print summary to user:**
   - List of files created (count + paths)
   - Hooks status (active / example-only)
   - 3 next-step suggestions:
     1. Commit changes: `git add context/ .claude/ CLAUDE.md && git commit -m "feat: initialize living-context vault"`
     2. Validate: `/context-status`
     3. Preencher TODOs em `context/tour.md`, `context/glossary.md`, `context/<domain>/overview.md`
   - Disclaimer: "Arquivos contêm placeholders TODO que esperam preenchimento manual — o vault não está completo até você preencher esses TODOs."

3. **Exit cleanly.** Do not re-run any phase.
```

- [ ] **Step 9: Verify SKILL.md structure**

Run: `grep -c "^## Phase" skills/living-context/SKILL.md`
Expected: `6`.

Run: `wc -l skills/living-context/SKILL.md`
Expected: <500 lines per Anthropic skill-creator guidance.

- [ ] **Step 10: Commit**

```bash
git add skills/living-context/SKILL.md
git commit -m "feat(living-context): rewrite SKILL.md with v2 6-phase workflow"
```

---

### Task 7: Rewrite `skills/update-context/SKILL.md` (7-step flow)

**Files:**
- Rewrite: `skills/update-context/SKILL.md`

**Spec reference:** Section 7.2.

- [ ] **Step 1: Read current SKILL.md**

Run: `cat skills/update-context/SKILL.md`

- [ ] **Step 2: Write new frontmatter + intro**

Replace entire content with:
```markdown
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
```

- [ ] **Step 3: Write the 7-step flow**

Append:
```markdown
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

Output: deduplicated list of vault files that need updates.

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
2. Append entry to `context/changelog.md`:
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
- Mudança em padrão de arquivura (ex: introdução de feature flag system)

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

Reporte achados. NÃO consserte automaticamente.

## Exit

Imprimir resumo:
- Quantos arquivos do vault foram atualizados (e quais)
- ADR(s) criada(s) (se houver)
- Achados do mini-validate (se houver)
- Próximo passo sugerido: "Commit: `git add context/ && git commit -m 'docs(vault): sync após <descrição curta>'`"
```

- [ ] **Step 4: Verify structure**

Run: `grep -c "^### Step" skills/update-context/SKILL.md`
Expected: `7`.

Run: `wc -l skills/update-context/SKILL.md`
Expected: ~150-250 linhas.

- [ ] **Step 5: Commit**

```bash
git add skills/update-context/SKILL.md
git commit -m "feat(update-context): rewrite SKILL.md with 7-step targeted update flow"
```

---

### Task 8: Rewrite `skills/context-status/SKILL.md` (10 checks)

**Files:**
- Rewrite: `skills/context-status/SKILL.md`

**Spec reference:** Section 7.3 (10 checks table).

- [ ] **Step 1: Read current SKILL.md**

Run: `cat skills/context-status/SKILL.md`

- [ ] **Step 2: Write entire skill**

Replace entire content with:
```markdown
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

Grep across all vault `.md` files for refs matching `[a-zA-Z0-9_./-]+\.[a-z]+:[0-9]+`:
```bash
grep -rEohn "[a-zA-Z0-9_./-]+\.[a-z]+:[0-9]+" context/ | sort -u
```
For each ref `path:line`:
- Check file exists from repo root: `[ -f "$path" ]`
- If exists, check line number is within file: `[ "$line" -le "$(wc -l < "$path")" ]`
- If either fails → finding with severity 🚨 broken.

### Check 3: Broken wikilinks `[[note]]`

Grep for `\[\[[a-zA-Z0-9_-]+\]\]` in vault. For each, check if target file exists (try `.md` extension if needed, search vault tree). Broken → 🚨.

### Check 4: ADR missing `Status:` or `Data:`

For each `context/adrs/*.md` (excluding `README.md` and `archived/`):
```bash
grep -L "^- \*\*Status:\*\*" context/adrs/*.md
grep -L "^- \*\*Data:\*\*" context/adrs/*.md
```
Each match → 🚨 invalid ADR.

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
```

- [ ] **Step 3: Verify structure**

Run: `grep -c "^### Check" skills/context-status/SKILL.md`
Expected: `10`.

- [ ] **Step 4: Commit**

```bash
git add skills/context-status/SKILL.md
git commit -m "feat(context-status): rewrite SKILL.md with 10 health checks (read-only)"
```

---

## Phase 4: Docs & legacy

### Task 9: Freeze v1 prompt with header

**Files:**
- Modify: `prompt/living-context-prompt.md` (single edit: prepend header)

**Spec reference:** Section 9.2 (Option D).

- [ ] **Step 1: Read current file**

Run: `head -5 prompt/living-context-prompt.md`

- [ ] **Step 2: Prepend freeze header**

Use Edit tool: insert at the very top of the file (before any existing line):

```markdown
> **Nota (2026-05-18):** Este prompt corresponde à v1 do Living-Context.
> A v2 (lançada 2026-05-18) está disponível **apenas como plugin do Claude Code**
> — veja [README.md](../README.md#instalação). Este arquivo permanece como
> artefato de v1 para usuários que não podem instalar o plugin.
>
> A v2 introduz hooks de injeção automática, regras com `paths:` frontmatter,
> e um sistema de mapping "o que mudou → atualizar onde" que **não podem
> ser portados para um prompt prosa-only**.

---

```

- [ ] **Step 3: Verify**

Run: `head -10 prompt/living-context-prompt.md`
Expected: primeira linha começa com `> **Nota`.

- [ ] **Step 4: Commit**

```bash
git add prompt/living-context-prompt.md
git commit -m "docs(prompt): freeze v1 standalone prompt with v2 redirect header"
```

---

### Task 10: Rewrite `README.md` with v2 + "Migrando de v1"

**Files:**
- Rewrite: `README.md`

**Spec reference:** Section 4 (overview), Section 5 (structure), Section 7 (skills), Section 8 (hooks), Section 10 (rollout).

- [ ] **Step 1: Read current README**

Run: `cat README.md`

- [ ] **Step 2: Write new README**

Replace entire content with:

````markdown
# Living-Context

Plugin do Claude Code que mantém **memória viva do projeto** — um vault de documentação que Claude lê e atualiza durante as sessões.

**Versão atual:** 2.0.0
**Idioma do vault gerado:** PT-BR (default) ou EN (opcional)

---

## O que é

A v2 produz três artefatos coordenados em qualquer projeto:

1. **Vault** (`context/`) — markdown estruturado: `CONTEXT.md` (índice), `activeContext.md` (estado atual), `tour.md`, `glossary.md`, ADRs numerados, runbooks, pasta por domínio adaptativa.
2. **Contrato** (`CLAUDE.md` + `.claude/instructions/*`) — regras que dizem ao Claude *quando* ler *o quê* e *quando* atualizar *o quê*.
3. **Enforcement opt-in** (`.claude/hooks/*`) — scripts fail-open que injetam `activeContext.md` + changelog recente automaticamente em cada sessão e antes da compactação.

Três skills:

- `/living-context` — cria o vault e o contrato.
- `/update-context` — atualiza o vault após mudanças significativas (lê só arquivos relevantes via mapping table).
- `/context-status` — audita o vault (read-only): drift, refs quebradas, ADRs inválidos, invariantes violados.

## Instalação

```bash
# Em um projeto qualquer:
/plugin install ./caminho-para-este-repo

# Ou clone e instale:
git clone <repo-url> ~/.claude/plugins/living-context
/plugin install ~/.claude/plugins/living-context
```

## Uso básico

```
# Em um projeto sem vault ainda:
/living-context

# (a skill faz 4-5 perguntas: tipo de projeto, domínios, idioma, hooks)

# Após mudanças significativas no código:
/update-context

# A qualquer momento, para auditar:
/context-status
```

## Compatibilidade com ferramentas

| Ferramenta | Skill | Slash command | Hooks | Prompt standalone |
|------------|:-----:|:-------------:|:-----:|:-----------------:|
| Claude Code | ✅ | ✅ | ✅ | ✅ (v1 freeze) |
| ChatGPT / outros | — | — | — | ✅ (v1 freeze; sem hooks) |

A v2 só está disponível como plugin do Claude Code. O arquivo `prompt/living-context-prompt.md` continua disponível em v1 para quem não pode instalar o plugin (sem hooks ou auto-load).

## Estrutura gerada (exemplo, projeto fullstack)

```
<seu-projeto>/
├── CLAUDE.md                          # ganha bloco "## Living Context"
├── context/
│   ├── CONTEXT.md
│   ├── activeContext.md
│   ├── tour.md
│   ├── glossary.md
│   ├── changelog.md
│   ├── adrs/
│   ├── runbooks/
│   ├── backend/
│   ├── frontend/
│   └── diagrams/
└── .claude/
    ├── instructions/
    │   ├── context-living.md
    │   └── entry-points.md
    ├── rules/
    │   ├── backend/
    │   └── frontend/
    ├── hooks/                         # se você ativou
    │   ├── digest.sh
    │   └── stop.sh
    └── settings.json                  # entradas dos hooks
```

## Hooks (opt-in)

Na Fase 1 da skill, você é perguntado se quer instalar hooks. Se sim:

- **`SessionStart`** + **`PreCompact`**: rodam `digest.sh` que imprime `activeContext.md`, as entradas mais recentes do changelog (topo, newest-first), e `git status` — output vai pro contexto do Claude.
- **`Stop`**: não é instalado por default mesmo com opt-in (nag opcional via `settings.example.json`).

Todos os hooks são **fail-open**: erro no script → stdout vazio → sessão segue normal. Vars de ambiente:
- `LIVING_CONTEXT_VAULT` (default: `context`) — caminho do vault
- `LIVING_CONTEXT_DISABLE` (set para qualquer valor) — desliga hooks temporariamente

## Migrando de v1

A v2 quebra o formato de vault da v1 (clean break). Não há migração automática. Para um repo com vault v1 existente:

1. Renomeie `context/` → `context-v1-archive/`.
2. Rode `/living-context` para criar o vault v2.
3. Para cada arquivo relevante em `context-v1-archive/`:
   - Conteúdo arquitetural → criar ADR em `context/adrs/NNNN-<slug>.md`
   - Procedimentos passo-a-passo → criar `context/runbooks/<nome>.md`
   - Estado atual / próximas etapas → mover para `context/activeContext.md`
4. Apague `context-v1-archive/` quando estiver satisfeito.
5. Atualize `CLAUDE.md` para remover qualquer referência a `context/01-*/`. A skill `/living-context` insere um bloco delimitado por marcadores HTML que sobrescreve o bloco v1.

## Diferenciais vs. outros plugins de memória

| Feature | Living-Context v2 | Cline Memory Bank | Cursor Memory Bank |
|---------|:-----------------:|:-----------------:|:------------------:|
| Estrutura adaptativa por tipo de projeto | ✅ | ❌ (6 arquivos fixos) | ❌ |
| Tabela "o que mudou → atualizar onde" | ✅ | ❌ | ❌ |
| `paths:` frontmatter para auto-load por área | ✅ | ❌ | ✅ |
| Hooks fail-open opt-in | ✅ | ❌ | ❌ |
| Health-check read-only (`/context-status`) | ✅ | ❌ | ❌ |
| Mapping table com >30 linhas adaptadas ao projeto | ✅ | ❌ | ❌ |
| Compatível com Obsidian | ✅ | ❌ | ❌ |

## Spec & roadmap

- Spec completo: [`docs/superpowers/specs/2026-05-18-living-context-v2-design.md`](docs/superpowers/specs/2026-05-18-living-context-v2-design.md)
- Plano de implementação: [`docs/superpowers/plans/2026-05-18-living-context-v2.md`](docs/superpowers/plans/2026-05-18-living-context-v2.md)

## Licença

MIT
````

- [ ] **Step 3: Verify**

Run: `grep -c "^## " README.md`
Expected: ~10 (h2 headings).

Run: `grep -q "Migrando de v1" README.md && echo "✓"`
Expected: `✓`.

- [ ] **Step 4: Commit**

```bash
git add README.md
git commit -m "docs(readme): rewrite for v2 with installation, structure, migration guide"
```

---

### Task 11: Update this repo's `CLAUDE.md`

**Files:**
- Modify: `CLAUDE.md` (this repo)

**Spec reference:** Section 9.3.

- [ ] **Step 1: Read current CLAUDE.md**

Run: `cat CLAUDE.md`

- [ ] **Step 2: Rewrite — update structure section to reflect v2 inventory**

Replace entire content with:

````markdown
# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What This Repo Is

A Claude Code plugin (v2.0.0) that ships three skills and three slash commands for creating and maintaining living documentation vaults. There is no build step, no test runner, and no compiled output — the deliverable is the skill files themselves.

## Project Structure

```
.claude-plugin/plugin.json                # Plugin manifest (name, version 2.0.0, author, repo)
commands/
  living-context.md                       # /living-context slash command (thin wrapper)
  update-context.md                       # /update-context slash command
  context-status.md                       # /context-status slash command
skills/living-context/
  SKILL.md                                # Create vault (6-phase workflow with hook opt-in)
  references/
    templates.md                          # 12 vault content templates (CONTEXT, activeContext, ADRs, etc.)
    hooks/
      digest.sh                           # Literal fail-open script (SessionStart + PreCompact)
      stop.sh                             # Literal fail-open script (Stop nag — opt-in dentro do opt-in)
    instructions/
      context-living.md.template          # Canonical "what changed → update where" mapping
      entry-points.md.template            # "Where to find X in code" tables
    settings.json.snippet                 # JSON merged into project's .claude/settings.json if hooks=yes
    settings.example.json                 # JSON template printed if hooks=no
skills/update-context/SKILL.md            # 7-step targeted update flow (reads only mapped vault files)
skills/context-status/SKILL.md            # 10 read-only health checks
prompt/living-context-prompt.md           # FROZEN at v1 with v2-redirect header
README.md                                 # v2 installation, usage, structure, migration guide
docs/superpowers/
  specs/                                  # Design specs
  plans/                                  # Implementation plans
```

## How the Plugin Works (v2)

1. **`plugin.json`** registers the plugin with the Claude Code harness (version 2.0.0).
2. **`SKILL.md`** in each skill folder is loaded verbatim when triggered. The frontmatter `description:` field controls auto-invocation (pushy phrasing per Anthropic guidance).
3. **`commands/*.md`** are thin wrappers — all logic lives in the skill. They give users discoverability via autocomplete and `/help`.
4. **`references/templates.md`** is loaded by `living-context` Phase 3 to write vault content.
5. **`references/hooks/*.sh`** are literal scripts copied verbatim to user's `.claude/hooks/` if they opt in during Phase 1. Fail-open by construction (set +e, command guards, exit 0 always).
6. **`references/instructions/*.template`** are markdown templates copied to user's `.claude/instructions/` in Phase 4. The mapping table in `context-living.md.template` is the canonical "what changed → update where" lookup.
7. **`references/settings.json.snippet`** is JSON merged into user's `.claude/settings.json` via idempotent strategy (6 cases — see spec Section 8.5).
8. **`skills/update-context/SKILL.md`** and **`skills/context-status/SKILL.md`** are the two additional skills with disjoint responsibilities (write vs. read-only). They reference `skills/living-context/references/templates.md` for format consistency.
9. **`prompt/living-context-prompt.md`** is frozen at v1 — it documents itself as legacy at the top via the freeze header.

## Key Conventions

- **Language:** README and `prompt/living-context-prompt.md` are in **PT-BR**. `SKILL.md` files and `references/templates.md` are in **English** (for portability). Vault content generated by `/living-context` defaults to **PT-BR** (user can pick EN in Phase 1).
- **Skill trigger phrases** are defined in `SKILL.md`'s `description:` frontmatter field. Pushy phrasing — include both English and Portuguese variants.
- **Templates in `references/templates.md`** must stay consistent with what `SKILL.md` Phases 2–3 produce. If you change vault structure in one, update the other.
- **The `<!-- BEGIN: Living Context -->` / `<!-- END: Living Context -->` HTML markers** in `CLAUDE.md` template (template 11 in `references/templates.md`) and `SKILL.md` Phase 4 must match exactly — used for idempotent re-insertion.
- **Hook scripts (`digest.sh`, `stop.sh`)** must remain fail-open: `set +e` at top, every external call guarded (`command -v git`, `[ -f ... ]`), `exit 0` always. **Test**: `LIVING_CONTEXT_VAULT=/nonexistent ./digest.sh; echo $?` must print `0`.
- **`settings.json` merge logic** in `living-context` Phase 5 must back up the existing file to `settings.json.bak` before any in-memory mutation.
- **Skills `update-context` and `context-status`** share the same significance filter and may cross-reference `skills/living-context/references/templates.md` and `references/instructions/context-living.md.template` for canonical mappings.

## Installing / Testing the Plugin Locally

```bash
# Install for local testing in Claude Code
/plugin install ./

# Trigger the skill manually in any project
crie um living context para este projeto

# Validation cobaias (see plan Phase 5):
# 1. Dogfood — run on this plugin itself
# 2. Web fullstack — Next.js + Prisma sample
# 3. Monorepo — Turborepo or pnpm workspaces sample
```

There is no automated test suite. Validation is manual via the cobaias above. Critério de sucesso por cobaia: vault gerado bate com spec Section 5 sem intervenção manual além das respostas a `AskUserQuestion`.

## When Modifying the Plugin

- **Adding a new vault file type**: add the template to `references/templates.md` AND document when to create it in `skills/living-context/SKILL.md` Phase 2 or 3.
- **Changing the "what changed → update where" mapping**: update `references/instructions/context-living.md.template`. The skill copies this verbatim.
- **Adding trigger phrases**: edit the `description:` block in the relevant `SKILL.md`. Be pushy.
- **Bumping version**: update `version` in `.claude-plugin/plugin.json`.
- **Changing the "significant change" definition**: update it in `skills/update-context/SKILL.md` Step 2 AND `skills/context-status/SKILL.md` (Check 8 references it indirectly).
- **Adding a hook**: add script in `references/hooks/`, add entry in `references/settings.json.snippet`, document in README "Hooks (opt-in)" section, document fail-open contract.
- **Adding a slash command**: create a `.md` file in `commands/` and a corresponding skill in `skills/`.

## Spec & Plan

- Current spec: `docs/superpowers/specs/2026-05-18-living-context-v2-design.md`
- Implementation plan: `docs/superpowers/plans/2026-05-18-living-context-v2.md`
````

- [ ] **Step 3: Verify**

Run: `grep -c "^## " CLAUDE.md`
Expected: ~7 h2 headings.

- [ ] **Step 4: Commit**

```bash
git add CLAUDE.md
git commit -m "docs(claude-md): update for v2 structure, hooks fail-open contract, validation strategy"
```

---

## Phase 5: Validation (manual cobaias)

> Validação manual — sem suíte automatizada. Cada cobaia é uma sessão de Claude Code separada.

### Task 12: Dogfood validation

**Cobre:** caso CLI / Lib / Plugin (este próprio repo).

- [ ] **Step 1: Install plugin locally**

Run: `/plugin install /home/marcoslima/Documentos/projetos/Living-Context`
Expected: confirmação de install.

- [ ] **Step 2: Run /living-context on this repo**

Run: `/living-context`
Expected: skill faz Q1-Q4 (Q5 não, não é monorepo).

Respostas esperadas:
- Q1 = "CLI / Lib / Plugin"
- Q2 = sugerir `core/`, `plugins/` ou similar baseado em `commands/`, `skills/`
- Q3 = "PT-BR (default)"
- Q4 = "Sim — auto-wire em .claude/settings.json"

- [ ] **Step 3: Verify structure created**

Run: `find context/ -type f | sort && find .claude/ -type f | sort`
Expected: estrutura conforme spec Section 5 (CONTEXT.md, activeContext.md, tour.md, glossary.md, changelog.md, adrs/, runbooks/, <domain>/, diagrams/, .claude/instructions/, .claude/rules/, .claude/hooks/).

- [ ] **Step 4: Verify CLAUDE.md got Living Context block**

Run: `grep -c "BEGIN: Living Context" CLAUDE.md && grep -c "END: Living Context" CLAUDE.md`
Expected: `1` e `1`.

- [ ] **Step 5: Verify hooks merged into settings.json**

Run: `jq '.hooks.SessionStart[0].hooks[0].command' .claude/settings.json`
Expected: `".claude/hooks/digest.sh"`.

- [ ] **Step 6: Verify hooks executable + fail-open**

Run: `LIVING_CONTEXT_VAULT=/nonexistent .claude/hooks/digest.sh; echo "exit=$?"`
Expected: `exit=0` com stdout vazio.

- [ ] **Step 7: Simulate session — abrir nova sessão Claude Code**

Manual: feche e reabra sessão. Observe que primeiro turn da nova sessão recebe content de `activeContext.md` injetado via hook.

Critério: se Claude responder a "qual é o foco atual deste projeto" sem precisar abrir nenhum arquivo manualmente → hook está funcionando.

- [ ] **Step 8: Run /context-status**

Run: `/context-status`
Expected: relatório com 0 broken, possivelmente algumas stale (esperado em vault novo: TODOs em tour.md/glossary.md).

- [ ] **Step 9: Fazer 1 mudança trivial + 1 significativa no código**

- Trivial: alterar 1 typo em algum comentário (não deve disparar update).
- Significativa: adicionar nova função export em algum arquivo (deve disparar update).

- [ ] **Step 10: Run /update-context**

Run: `/update-context`
Expected: skill identifica só a mudança significativa, propõe diff em arquivo do vault apropriado, pergunta confirmação.

- [ ] **Step 11: Cleanup**

Esta cobaia gerou vault no próprio repo. Decidir: (a) commitar como exemplo de "plugin documentando a si mesmo" ou (b) reverter via `git stash` / `git restore`.

Recomendado: commitar. É testemunho de que o plugin funciona em si mesmo.

```bash
git add context/ .claude/ CLAUDE.md  # (CLAUDE.md tem o bloco novo)
git commit -m "feat: dogfood — initialize living-context vault for this plugin itself"
```

---

### Task 13: Web fullstack cobaia (Next.js + Prisma)

**Cobre:** caso Web fullstack — adaptividade `backend/` + `frontend/` + `domain/`.

- [ ] **Step 1: Criar projeto cobaia em pasta temp**

```bash
mkdir -p /tmp/lc-cobaia-next && cd /tmp/lc-cobaia-next
git init
npx create-next-app@latest . --typescript --tailwind --app --no-eslint --use-pnpm
pnpm add prisma @prisma/client
git add -A && git commit -m "initial: next.js + prisma cobaia"
```

- [ ] **Step 2: Rodar /living-context**

Espere:
- Q1 = "Web fullstack" detectado automaticamente
- Q2 = sugerir `backend/`, `frontend/`, `domain/`
- Q3 = "PT-BR"
- Q4 = "Sim"

- [ ] **Step 3: Verificar estrutura**

Mesmos checks do Task 12 Step 3-6.

- [ ] **Step 4: Verificar regras geradas para Next.js**

Run: `cat .claude/rules/frontend/*.md`
Expected: regras detectando App Router (Server Components default, "use client" rule, etc.).

Run: `cat .claude/rules/backend/*.md`
Expected: se detectou Prisma, regras para query placement.

- [ ] **Step 5: Cleanup**

Decidir: deletar pasta cobaia ou guardar como exemplo público. Recomendado: deletar para limpeza.

```bash
cd /home/marcoslima/Documentos/projetos/Living-Context
rm -rf /tmp/lc-cobaia-next
```

---

### Task 14: Monorepo cobaia (Turborepo)

**Cobre:** caso mais comum de falha em produção — detecção e fluxo de monorepo.

- [ ] **Step 1: Criar projeto cobaia**

```bash
mkdir -p /tmp/lc-cobaia-mono && cd /tmp/lc-cobaia-mono
npx create-turbo@latest . --no-install
git init && git add -A && git commit -m "initial: turborepo cobaia"
```

- [ ] **Step 2: Rodar /living-context**

Espere:
- Detecção de monorepo (turbo.json presente) → Q5 aparece
- Q5: "Vault unificado no root" OU "Vault por sub-projeto + root cross-cutting"

- [ ] **Step 3: Testar primeiro com Q5 = "Vault unificado"**

Verificar que `context/` está só no root, com `<domain>/` cobrindo cada workspace (`apps/`, `packages/`).

- [ ] **Step 4: Limpar e testar Q5 = "Per sub-projeto"**

```bash
rm -rf context/ .claude/ CLAUDE.md
/living-context  # responder Q5 = "per sub-projeto"
```

Verificar que skill loopa: cria `apps/<app>/context/` + `packages/<pkg>/context/` + `context/` root para cross-cutting. Sem re-invocação manual.

- [ ] **Step 5: Cleanup**

```bash
cd /home/marcoslima/Documentos/projetos/Living-Context
rm -rf /tmp/lc-cobaia-mono
```

---

### Task 15 (stretch): CLAUDE.md-conflict cobaia

**Cobre:** caminho de maior risco — merge HTML-delimitado em `CLAUDE.md` pré-populado.

- [ ] **Step 1: Criar projeto cobaia com CLAUDE.md existente**

```bash
mkdir -p /tmp/lc-cobaia-conflict && cd /tmp/lc-cobaia-conflict
git init
echo "# CLAUDE.md\n\nProject rules:\n- Always use TypeScript strict mode\n- Prefer composition over inheritance" > CLAUDE.md
echo '{"name":"test","version":"1.0.0"}' > package.json
git add -A && git commit -m "initial"
```

- [ ] **Step 2: Rodar /living-context**

- [ ] **Step 3: Verificar que CLAUDE.md NÃO perdeu o conteúdo prévio**

Run: `grep -q "TypeScript strict mode" CLAUDE.md && grep -q "BEGIN: Living Context" CLAUDE.md && echo "✓ ambos presentes"`
Expected: `✓ ambos presentes`.

- [ ] **Step 4: Verificar idempotência**

Run de novo: `/living-context` (deveria pegar no Guard, recusar, sugerir update-context).

- [ ] **Step 5: Cleanup**

```bash
cd /home/marcoslima/Documentos/projetos/Living-Context
rm -rf /tmp/lc-cobaia-conflict
```

---

## Encerramento

Ao fim das tasks:

- [ ] Rodar `git log --oneline` — verificar que há ~11-13 commits limpos (1 por task + 0-2 por validação)
- [ ] Push para remote: `git push origin main` (ou push da branch v2-implementation se usou worktree)
- [ ] Tag de release: `git tag v2.0.0 && git push --tags`
- [ ] Marcar este plano como executado: mover para `docs/superpowers/plans/done/` (ou criar branch de archive)

---

## Anti-skills (não fazer)

- **Não criar suíte de testes automatizada.** A spec é explícita: validação é manual via cobaias. Suíte de testes para um plugin de markdown é over-engineering.
- **Não migrar vaults v1 automaticamente.** Spec Section 10: clean break + seção README "Migrando de v1".
- **Não tocar em `prompt/living-context-prompt.md` além do header.** Spec Section 9.2 Opção D: freeze.
- **Não shipar hooks `.ps1` para Windows.** Spec Section 8.7: documentar requisito de Git Bash, não duplicar.
- **Não shipar skill `/migrate-v1-to-v2`.** Spec Section 10: não há o que migrar automatizadamente.
- **Não adicionar dependências externas (`jq`, `yq`, etc.).** Hooks são POSIX shell puro; merge de settings.json é via Read/Write JSON in-memory.

---

## References

- Spec: `docs/superpowers/specs/2026-05-18-living-context-v2-design.md`
- Anthropic Skills repo (skill-creator best practices)
- Claude Code Hooks Guide (SessionStart matchers, fail-open guidance)
- gcb-hub reference implementation: `/home/marcoslima/Documentos/projetos/gcb-hub/.context/`
