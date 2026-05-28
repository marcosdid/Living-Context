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

## 1. `CONTEXT.md` template

````markdown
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
| Subir o projeto localmente            | `runbooks/run-locally.md` _(quando criado)_               |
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
│   ├── NNNN-<slug>.md
│   └── archived/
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
````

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

## 5. `changelog.md` template

```markdown
# Changelog

> Log cronológico do vault. Cada entry referencia: data, tipo, arquivos
> tocados (vault e/ou código), e ADR se for o caso.
> **Entradas mais recentes no topo** (prepend, nunca append).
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

## 6. `adrs/README.md` template

````markdown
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
````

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
| [troubleshoot.md](troubleshoot.md) | Diagnosticar bug em produção (quando criado) |
| [deploy.md](deploy.md) | Deploy para produção (quando criado) |
| [rollback.md](rollback.md) | Reverter um deploy (quando criado) |
| `run-locally.md` _(quando criado)_ | Subir o projeto na máquina local |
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

## 10. `diagrams/system-overview.md` template

````markdown
# System Overview

> Diagrama em mermaid do fluxo macro do sistema.

> _Última revisão: YYYY-MM-DD_

```mermaid
flowchart LR
    User[User] -->|HTTPS| API[API Layer]
    API -->|reads/writes| DB[(Database)]
    API -->|publishes| Queue[Event Queue]
    Queue -->|consumes| Worker[Worker]
    Worker -->|reads/writes| DB
```

## Componentes principais

| Componente | Responsabilidade | Doc |
|------------|------------------|-----|
| API Layer | <responsabilidade> | [<DOMAIN>/modules.md](<DOMAIN>/modules.md) |
| Database | <responsabilidade> | [<DOMAIN>/environment.md](<DOMAIN>/environment.md) |
| Worker | <responsabilidade> | [<DOMAIN>/modules.md](<DOMAIN>/modules.md) |
````

## 11. `CLAUDE.md` Living Context block

The skill writes this block between HTML markers so it can be re-located and replaced idempotently:

````markdown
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
````

## 12. `.claude/rules/<area>/<topic>.md` template

Rule files use frontmatter `paths:` so Claude Code auto-loads them when editing matching files. The skill creates 1 concrete file per detected domain, with heuristic seed content.

````markdown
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
````

### Seeds heurísticos por stack detectada

- **NestJS detectado** → seed regras para: controllers usam `@Controller`, DTOs via `class-validator`, services injetados via `@Injectable`, exceptions via filters
- **Next.js App Router detectado** → seed regras para: Server Components default, Client Components com `"use client"` no topo, Server Actions em arquivos `actions.ts`
- **Prisma detectado** → seed regras para: queries em service layer, nunca em controller, migrations sempre via `prisma migrate dev` em local
- **Stack desconhecida** → seed genérico apenas com cabeçalhos vazios
