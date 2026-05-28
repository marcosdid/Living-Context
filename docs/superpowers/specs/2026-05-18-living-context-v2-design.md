# Living-Context v2 — Design Spec

**Data:** 2026-05-18
**Autor:** marcosdid (com Claude Opus 4.7)
**Status:** Aprovado pelo autor, pendente de revisão de spec
**Versão alvo do plugin:** 2.0.0
**Decisão de compatibilidade:** clean break — sem retro-suporte para vaults v1

---

## 1. Objetivo

Reescrever o plugin Living-Context para que a memória do projeto seja **ativamente usada por Claude durante a sessão**, não apenas documentada de modo passivo. Resolver o problema-raiz da v1: a aplicação das regras é prosa em `CLAUDE.md`, em competição perdedora contra todo o resto do contexto da sessão.

A v2 entrega três artefatos coordenados (vault, contrato, enforcement) e três skills com responsabilidades disjuntas (create / write / read-only) sustentados por primitivas nativas do Claude Code (`@import`, `paths:` frontmatter, hooks fail-open opt-in).

---

## 2. Problema com v1

Auditoria identificou (em ordem de impacto):

1. **Sem entry-point para Claude.** `HOME.md` é navegação humana — Claude precisa seguir wikilinks para chegar a contexto relevante (mais tool calls, mais tokens).
2. **Sem mecanismo determinístico de re-injeção.** Prosa em `CLAUDE.md` não sobrevive à compactação automática.
3. **Sem roteamento "tarefa → arquivo".** Claude precisa raciocinar sobre o que ler — falha sob carga.
4. **`/update-context` lê todos os arquivos do vault.** Token bonfire em vault maduro.
5. **Sem auto-load por área editada.** Não usa primitivas do Claude Code (`paths:` frontmatter, `@import`).
6. **`/context-status` é descritivo, não validativo.** Não detecta drift, refs quebradas, órfãos.
7. **Bilingual filename drift** (`estrutura.md` vs `structure.md`) torna referências do `CLAUDE.md` frágeis.

---

## 3. Princípios de design (oriundos do debate de 3 advogados)

| # | Princípio | Origem |
|---|---|---|
| 1 | Vault ≠ contrato ≠ enforcement (três camadas físicas separadas, testáveis e desligáveis independentemente) | Síntese |
| 2 | Substrato gcb-hub: `CONTEXT.md` (intent index), `@import` chains, `paths:` frontmatter, ADRs numerados, glossary PT/EN/code | Advogado A (Wiki-Contract) |
| 3 | Um arquivo sempre-presente: `activeContext.md` (≤150 LOC, 4 seções obrigatórias) — empréstimo da Cline Memory Bank | Advogado B (Memory Bank) |
| 4 | Hooks fail-open opt-in. PreCompact é o crítico; SessionStart é o útil; Stop é opt-in dentro do opt-in | Advogado C (Hook-Augmented) |
| 5 | "Não raciocine; consulte" — tabela canônica em `.claude/instructions/context-living.md` mapeia "o que mudou → atualizar onde" (~30 linhas) | Síntese |
| 6 | Phased loading via `paths:` frontmatter (carregamento automático por arquivo editado, ~70% redução em tokens segundo benchmarks do Cursor) | Convergência A+B |
| 7 | Health-check validativo (`/context-status` detecta drift, broken refs, orphans, invariantes violados) — diferencial vs. demais plugins do mercado | Síntese |

---

## 4. Visão arquitetural — três artefatos

| Artefato | Localização | Função |
|---|---|---|
| **Vault** | `context/` (visível, comitado junto com código) | Conteúdo markdown puro em PT-BR (estrutura, decisões, runbooks, glossário, estado atual). |
| **Contrato** | `CLAUDE.md` + `.claude/instructions/*` | Regras que dizem ao Claude *quando* ler *o quê* e *quando* atualizar *o quê*. Imports via `@.claude/instructions/...`. |
| **Enforcement** (opt-in) | `.claude/hooks/*.sh` + entradas em `.claude/settings.json` | Hooks fail-open que injetam contexto automaticamente. Usuário decide ativar na Fase 1 da `/living-context`. |

### Três skills com responsabilidades disjuntas

- **`/living-context`** *(create, batch)* — 6 fases que scaffoldam vault + contrato + (opcional) hooks.
- **`/update-context`** *(write, incremental)* — re-audita e sincroniza vault após mudanças significativas no código.
- **`/context-status`** *(read-only, grátis)* — health-check que detecta drift e reporta sem consertar.

### Invariantes do vault (instaladas no CLAUDE.md e no CONTEXT.md)

1. **≤400 LOC por arquivo do vault.** Se passar, particione.
2. **Não copie código.** Use referências `path/file.ts:42`. Código copiado vira mentira em 2 semanas.
3. **Uma decisão por ADR.** ADR superseded vira stub redirecionador.
4. **Atualize JUNTO com a mudança, não depois.** "Vou atualizar amanhã" é o que mata o vault.
5. **Refs/wikilinks precisam estar vivos.** `/context-status` valida.

---

## 5. Estrutura de pastas

```
<repo-root>/
├── CLAUDE.md                          # contrato principal (modificado pelo /living-context)
├── context/                           # O VAULT (visível, comitado)
│   ├── CONTEXT.md                     # índice intent→file "Quero X / Vou em Y" + árvore ASCII
│   ├── activeContext.md               # ⭐ SEMPRE-PRESENTE — foco atual, ≤150 LOC
│   ├── tour.md                        # 1 página: produto + stack + onboarding 5min
│   ├── glossary.md                    # tabela 4 col: PT | EN | identifier | definição
│   ├── changelog.md                   # log cronológico datado, por Tipo
│   ├── adrs/                          # uma decisão por arquivo
│   │   ├── README.md                  # índice + template + legenda emoji (🟢🟡🔄⏸️)
│   │   ├── 0001-<slug>.md
│   │   └── archived/                  # superseded/removed
│   ├── runbooks/                      # procedimentos passo-a-passo
│   │   ├── README.md
│   │   ├── deploy.md
│   │   ├── rollback.md
│   │   └── add-feature.md
│   ├── <domínio>/                     # adaptativo — backend/, frontend/, mobile/, etc.
│   │   ├── overview.md
│   │   ├── modules.md
│   │   ├── environment.md
│   │   └── quality.md
│   └── diagrams/
│       └── system-overview.md         # mermaid
│
├── .claude/
│   ├── instructions/                  # @import-ed em CLAUDE.md
│   │   ├── context-living.md          # ⭐ tabela canônica "o que mudou → atualizar onde"
│   │   └── entry-points.md            # tabelas "onde encontrar X?" por área
│   ├── rules/                         # path-scoped, frontmatter `paths:` auto-load
│   │   └── <área>/<tópico>.md         # ex: backend/api-conventions.md
│   ├── hooks/                         # ⭐ OPCIONAL — só se usuário disse sim na Fase 1
│   │   ├── digest.sh                  # usado por SessionStart + PreCompact
│   │   └── stop.sh                    # comentado por default no settings.json
│   ├── settings.json                  # auto-wired SE hooks=sim
│   └── settings.example.json          # gerado SE hooks=não
```

### Adaptividade por tipo de projeto

Pasta `<domínio>/` é o ponto de variação. A skill `/living-context` detecta na Fase 1:

| Tipo de projeto | Pastas `<domínio>/` geradas |
|---|---|
| Web fullstack | `backend/`, `frontend/`, `domain/` |
| Backend / API | `api/`, `domain/`, `infra/` |
| Mobile | `mobile/`, `backend/` (se houver), `domain/` |
| CLI / Lib / Plugin | `core/`, `cli/` (ou `api-pública/`), `internals/` |
| Data pipeline | `pipelines/`, `models/`, `infra/` |

Os arquivos universais (`CONTEXT.md`, `activeContext.md`, `tour.md`, `glossary.md`, `changelog.md`, `adrs/`, `runbooks/`, `diagrams/`) e as 5 invariantes valem em todos os tipos.

### Os 4 arquivos que mudam tudo (vs. v1)

**`context/activeContext.md`** — sempre lido primeiro. 4 seções obrigatórias, ≤150 LOC totais:
- `## Em foco agora` — 1–3 itens, máximo
- `## Decisões recentes (últimos 7 dias)` — pré-ADR, ainda voláteis
- `## Gotchas vivos` — workarounds que ainda mordem
- `## Próximas etapas` — 3–5 bullets, prioridade explícita

Item >7 dias é evictado para `changelog.md` ou virou ADR. `/context-status` flagga `activeContext.md` velho (>7 dias sem update).

**`context/CONTEXT.md`** — índice de roteamento (não navegação humana). Topo do arquivo:

```markdown
| Quero...                              | Vou em                                         |
|---------------------------------------|------------------------------------------------|
| Entender o produto rapidamente        | tour.md                                        |
| Saber o que está em curso agora       | activeContext.md                               |
| Adicionar rota HTTP                   | runbooks/add-feature.md → backend/modules.md   |
| Migrar schema                         | adrs/ + backend/environment.md → glossary.md   |
| Subir local                           | runbooks/run-locally.md                        |
```

Claude não navega — consulta tabela.

**`.claude/instructions/context-living.md`** — tabela canônica "o que mudou → atualizar onde". ~30 linhas. Importada via `@.claude/instructions/context-living.md` no CLAUDE.md. Exemplo:

```markdown
| Tipo de mudança                  | Atualizar                                                |
|----------------------------------|----------------------------------------------------------|
| Nova rota HTTP                   | backend/modules.md + entry-points.md                     |
| Migração de schema               | ADR + backend/environment.md + glossary.md (se renomeou) |
| Novo feature flag                | activeContext.md + features.md + ADR                     |
| Decisão arquitetural             | adrs/NNNN-<slug>.md (novo) + activeContext.md            |
| Renomeação de identificador      | glossary.md + grep no vault (refs path:line)             |
```

**`.claude/rules/<área>/<tópico>.md`** — auto-load por arquivo editado. Frontmatter:

```yaml
---
paths:
  - "src/backend/**/*.ts"
  - "backend/**/*.controller.ts"
description: Convenções do backend NestJS — controllers, DTOs, validation, error handling
---
```

Quando Claude abre arquivo casando, o conteúdo é injetado automaticamente. Phased loading nativo.

---

## 6. Conteúdo do bloco `## Living Context` em `CLAUDE.md`

### Comportamento de inserção

| Cenário | Ação |
|---|---|
| `CLAUDE.md` não existe | Cria com header padrão + bloco Living Context |
| `CLAUDE.md` existe sem bloco Living Context | Insere bloco após "## Project Overview" (ou no topo, se ausente) |
| `CLAUDE.md` existe com bloco v1 (detecta via marcador) | Substitui inteiramente pelo v2 |

Marcadores HTML para inserção idempotente:

```html
<!-- BEGIN: Living Context (managed by /living-context plugin v2) -->
...
<!-- END: Living Context -->
```

`/update-context` re-localiza esses delimitadores para fazer updates idempotentes sem tocar no resto do CLAUDE.md.

### Conteúdo do bloco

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

---

## 7. Comportamento das 3 skills

### 7.1 `/living-context` (create) — fluxo de 6 fases

| Fase | O que faz |
|---|---|
| **1. Descoberta + decisões** | Lê root + package files (`package.json`, `pyproject.toml`, etc.). Pergunta 4 coisas via `AskUserQuestion`: (a) tipo de projeto (multiple choice baseado em stack detectado), (b) domínios principais (sugeridos a partir da estrutura de pastas), (c) idioma do vault (PT-BR default, opção EN), (d) **instalar hooks de injeção automática?** Imprime "scaffold plan" antes de criar arquivos. |
| **2. Scaffold** | Cria esqueleto: `context/` + pastas `<domínio>/` escolhidas + `adrs/README.md` + `runbooks/README.md`. Arquivos com headers e frontmatter; ainda vazios. |
| **3. Seed de conteúdo** | Lê `references/templates.md`. Preenche `tour.md` a partir de README/package.json. Preenche `glossary.md` com identificadores auto-detectados (exports/classes/constantes-chave); definições ficam vazias para o usuário. Preenche `<domínio>/overview.md` por área. Cria 1º ADR se houver decisão arquitetural implícita no código. Seed do `activeContext.md` = "Onboarding em andamento" + 3 placeholders. |
| **4. Contrato no CLAUDE.md** | Insere bloco delimitado por marcadores HTML. Cria `.claude/instructions/context-living.md` com tabela ~30 linhas adaptada ao tipo de projeto. Cria `.claude/instructions/entry-points.md`. **Cria 1 arquivo de regra concreto por domínio detectado** (ex: `backend/api-conventions.md`, `frontend/state.md`) com frontmatter `paths:` ajustado ao domínio — não apenas template vazio. Conteúdo seed por área é detectado heuristicamente (ex: detecta NestJS → seed de regras para controllers/DTOs/validation; detecta Next.js App Router → seed de regras para Server Components/Server Actions). |
| **5. Hooks (condicional)** | **Se Fase 1 = SIM**: cria `.claude/hooks/digest.sh` + `stop.sh` (chmod +x), merge em `.claude/settings.json` (detecta conflito → pergunta ao usuário). **Se NÃO**: cria `.claude/hooks/*.sh` mesmo assim, mas gera `.claude/settings.example.json` com instrução de 1 linha. |
| **6. Seed final** | Primeira entrada em `changelog.md` (data, "Vault inicializado"). Imprime resumo: arquivos criados, hooks status, próximos passos. Sugere: commitar → rodar `/context-status` para validar. |

**Guard:** se `context/` OU bloco Living Context em CLAUDE.md já existe → recusa, sugere `/update-context` ou `/context-status`.

**Triggers (em `description:` frontmatter):** "living context", "context vault", "set up project documentation", "document this project", "crie um living context", "configure a memória do projeto", "second brain do projeto".

### 7.2 `/update-context` (write) — fluxo de 7 passos

```
1. Discover delta    → git diff desde último changelog entry → lista de arquivos
2. Significance      → filtra (formatação/lockfile/test-only saem via significance filter)
3. Map to vault      → para cada diff, consulta .claude/instructions/context-living.md
                       → produz lista de SOMENTE os arquivos do vault que precisam mudar
4. Read targeted     → lê APENAS esses arquivos (NÃO "todos os vault files" como v1)
5. Propose diffs     → mostra diff por arquivo do vault; usuário confirma/revisa
6. Apply             → escreve updates + prepend changelog (newest-first) + bump activeContext.md
                       + se detectar decisão arquitetural (mudança em schema, signature
                         pública, troca de lib core, novo padrão arquitetural), pergunta
                         ao usuário (`AskUserQuestion`) se deve criar ADR; se sim, cria
                         `adrs/NNNN-<slug>.md` com template Context/Decision/Alternatives/
                         Consequences pré-preenchido com placeholders extraídos do diff
7. Mini-validate     → roda checks de context-status SÓ nos arquivos tocados
```

**Mudança crítica vs. v1:** v1 manda *"Read context/HOME.md and all vault files"* na primeira linha. Em vault maduro, isso explode o token budget. v2 lê só o subconjunto roteado pela tabela `context-living.md`.

**Triggers:** "atualize o context", "update memory bank", "sync vault", "registra essa mudança no context", "the vault is stale".

### 7.3 `/context-status` (read-only) — health-check

10 checagens, sem nenhum write:

| # | Check | Severidade |
|---|---|---|
| 1 | `activeContext.md` `mtime` > 7 dias | ⚠️ stale |
| 2 | Refs `path/file.ts:NN` apontando para arquivo/linha que não existe | 🚨 broken |
| 3 | Wikilinks `[[note]]` com alvo ausente | 🚨 broken |
| 4 | ADR sem header `Status:` ou `Data:` | 🚨 inválido |
| 5 | ADR com `🔄 Superseded by X` onde X não existe | 🚨 cadeia quebrada |
| 6 | Runbook não referenciado em `CONTEXT.md` nem em outro vault file | ℹ️ órfão |
| 7 | Arquivo em `<domínio>/` não referenciado em lugar nenhum | ℹ️ órfão |
| 8 | Item "em andamento" em `progress`/changelog sem update >14 dias | ⚠️ stale |
| 9 | Vault file > 400 LOC | ⚠️ invariante violado |
| 10 | Identificador em `glossary.md` que `grep` não encontra no código | ⚠️ drift |

**Output:** relatório estruturado por severidade, com `file:line` refs. **Não tenta consertar.**

**Triggers:** "context status", "audit vault", "verifica saúde do vault", "check context drift", "is the vault stale".

---

## 8. Hooks: fail-open, auto-wire e robustez

### 8.1 `.claude/hooks/digest.sh` (usado por SessionStart + PreCompact)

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

### 8.2 `.claude/hooks/stop.sh` (nag opcional)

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

### 8.3 Filosofia fail-open (5 contratos invioláveis)

| # | Contrato | Implementação |
|---|---|---|
| 1 | Nunca aborte por erro | `set +e` no topo |
| 2 | Toda stderr é silenciada | `2>/dev/null` em cada comando |
| 3 | Toda chamada externa é guardada | `command -v git`, `[ -f ... ]`, `git rev-parse --git-dir` |
| 4 | `exit 0` sempre | Nunca sinaliza falha ao harness |
| 5 | stdout vazio é aceitável | Sessão segue sem injeção |

**Pior caso:** script erra → stdout vazio → sessão idêntica a "sem hook". Nunca degradação.

### 8.4 Auto-wire em `.claude/settings.json` (se usuário disse SIM na Fase 1)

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

`Stop` hook **NÃO** é instalado por default mesmo com opt-in. Fica em `settings.example.json` comentado via `_comment_Stop` keys.

### 8.5 Estratégia de merge (idempotente)

```
caso 1: settings.json não existe              → cria com bloco acima
caso 2: existe, sem chave "hooks"             → adiciona chave "hooks" com nossas entradas
caso 3: existe, "hooks.SessionStart" vazio    → preenche
caso 4: existe, "hooks.SessionStart" populado → APPEND nossa entry ao array
                                                (ambos hooks rodam; ordem preservada)
caso 5: existe, já contém digest.sh           → no-op (idempotente)
caso 6: conflito (mesmo matcher, script ≠)    → pergunta ao usuário antes de tocar
```

Implementação: ler como JSON, mutar in-memory, escrever de volta com `JSON.stringify(..., null, 2)`. Sem `sed`.

### 8.6 Variáveis de ambiente respeitadas

| Variável | Default | Função |
|---|---|---|
| `LIVING_CONTEXT_VAULT` | `context` | Caminho da pasta do vault (permite renomear) |
| `LIVING_CONTEXT_DISABLE` | (não setada) | Se setada, todos hooks viram no-op (debugging) |

### 8.7 Cross-platform

- **macOS / Linux / WSL**: bash nativo.
- **Windows nativo**: requer Git Bash (vem com Git for Windows). README documenta. Não shipamos `.ps1` por default.
- **CI sem git**: `command -v git` falha graciosamente.

---

## 9. Templates, standalone prompt, inventário, validação

### 9.1 `skills/living-context/references/templates.md` — reescrita completa

| Template | Status v2 | Origem |
|---|---|---|
| `CONTEXT.md` (índice + tabela "Quero / Vou em") | **novo** | gcb-hub |
| `activeContext.md` (4 seções, ≤150 LOC) | **novo** | Cline (adaptado) |
| `tour.md` (1 página: produto + stack) | **novo** | gcb-hub |
| `glossary.md` (tabela 4-col PT/EN/identifier/def) | **novo** | gcb-hub |
| `changelog.md` (dated entries by Type) | mantido | v1 |
| `adrs/README.md` (template + legenda emoji) | **novo** | gcb-hub |
| `adrs/NNNN-<slug>.md` (Context/Decision/Alternatives/Consequences) | **novo** | gcb-hub |
| `runbooks/README.md` + exemplo `add-feature.md` | **novo** | gcb-hub |
| `<domínio>/overview.md` + `modules.md` + `environment.md` + `quality.md` | **novo** | gcb-hub |
| `diagrams/system-overview.md` (mermaid skeleton) | **novo** | gcb-hub |
| `CLAUDE.md` block (delimitado por marcadores HTML) | reescrito | v2 spec |
| `.claude/instructions/context-living.md.template` | **novo** | v2 spec |
| `.claude/instructions/entry-points.md.template` | **novo** | gcb-hub |
| `.claude/rules/<área>/<tópico>.md.template` (frontmatter `paths:`) | **novo** | gcb-hub |
| `.claude/hooks/digest.sh` (literal) | **novo** | v2 spec |
| `.claude/hooks/stop.sh` (literal) | **novo** | v2 spec |
| `.claude/settings.json` snippet (para merge) | **novo** | v2 spec |
| `.claude/settings.example.json` (com `_comment_N`) | **novo** | v2 spec |

Templates em **inglês**; conteúdo gerado em **PT-BR** (escolha do usuário na Fase 1). Scripts shell são linguísticamente neutros.

### 9.2 Standalone prompt: Opção D — Freeze v1 + header

**Decisão:** não modificar `prompt/living-context-prompt.md`. Adicionar 1 bloco no topo:

```markdown
> **Nota (2026-05-18):** Este prompt corresponde à v1 do Living-Context.
> A v2 (lançada 2026-05-18) está disponível **apenas como plugin do Claude Code**
> — veja [README.md](../README.md#instalação). Este arquivo permanece como
> artefato de v1 para usuários que não podem instalar o plugin.
>
> A v2 introduz hooks de injeção automática, regras com `paths:` frontmatter,
> e um sistema de mapping "o que mudou → atualizar onde" que **não podem
> ser portados para um prompt prosa-only**.
```

Zero manutenção depois disso. Não destrói investimento prévio. Não promete paridade que não pode entregar.

### 9.3 Inventário de mudanças neste repo

| Arquivo | Ação | Esforço |
|---|---|---|
| `.claude-plugin/plugin.json` | bump version 2.0.0 | trivial |
| `commands/living-context.md` | refinar trigger phrases | trivial |
| `commands/update-context.md` | refinar trigger phrases | trivial |
| `commands/context-status.md` | refinar trigger phrases | trivial |
| `skills/living-context/SKILL.md` | **reescrita completa** (6 fases novas) | alto |
| `skills/living-context/references/templates.md` | **reescrita completa** (18 templates) | alto |
| `skills/living-context/references/hooks/digest.sh` | **novo arquivo** | médio |
| `skills/living-context/references/hooks/stop.sh` | **novo arquivo** | baixo |
| `skills/living-context/references/settings.json.snippet` | **novo arquivo** | baixo |
| `skills/living-context/references/settings.example.json` | **novo arquivo** | baixo |
| `skills/living-context/references/instructions/context-living.md.template` | **novo arquivo** | médio |
| `skills/living-context/references/instructions/entry-points.md.template` | **novo arquivo** | médio |
| `skills/update-context/SKILL.md` | **reescrita** (fluxo 7-step) | médio |
| `skills/context-status/SKILL.md` | **reescrita** (10 checks) | médio |
| `prompt/living-context-prompt.md` | header de freeze v1 | trivial |
| `README.md` | atualizar tudo + seção "Migrando de v1" | médio |
| `CLAUDE.md` (deste repo) | atualizar estrutura do projeto + invariantes | baixo |

Total: ~17 arquivos tocados, sendo ~6 reescritas grandes, ~7 arquivos novos, ~4 ajustes pequenos.

### 9.4 Casos-limite e mitigações

| Caso-limite | Comportamento esperado | Mitigação |
|---|---|---|
| Projeto sem git | `digest.sh` pula seção git via `git rev-parse --git-dir` | fail-open contemplado |
| Monorepo (múltiplos `package.json`) | Skill detecta na Fase 1, pergunta: (a) vault unificado no root, (b) vault por sub-projeto. Se (b), skill **loopa em invocação única** sobre cada sub-projeto detectado, criando 1 vault por package + 1 vault "root" comum para decisões cross-cutting. Não exige re-invocação do `/living-context`. | `AskUserQuestion` + loop na Fase 1 |
| `context/` já existe | `/living-context` recusa, sugere `/update-context` | guard explícito |
| `CLAUDE.md` com bloco Living Context v1 | `/living-context` detecta marcadores antigos, oferece substituição | reuso de delimitadores HTML |
| Conflito em `settings.json` | Skill pergunta: append ou substituir? | merge strategy caso 6 |
| Projeto muito grande (>10k arquivos) | Auto-detecção da Fase 1 limita scan a `package.json`, `pyproject.toml`, etc. | heurística no SKILL.md Fase 1 |
| Windows nativo sem Git Bash | Hooks não funcionam | README documenta requisito; vault sem hooks ainda funciona |
| Plan mode | `/living-context` cria vault só após ExitPlan | skill checa permission mode no início |

### 9.5 Validação manual — 3 cobaias canônicas + 1 stretch

Sem suíte automatizada. Validação = rodar `/living-context`, `/update-context` e `/context-status` em projetos representativos.

| Cobaia | Cobre | Status |
|---|---|---|
| 1. **Dogfood** — este próprio plugin documenta a si mesmo | CLI / lib / plugin — caso adaptativo `core/` + `cli/` + `internals/` | obrigatório (custo zero) |
| 2. **Web fullstack desconhecido** (Next.js + Prisma) | Fresh install em codebase nova, caso `backend/` + `frontend/` + `domain/` | obrigatório |
| 3. **Monorepo** (Turborepo ou pnpm workspaces) | Falha mais comum em produção: onde mora o `context/`? root? per-package? | obrigatório |
| 4. **CLAUDE.md conflitante** (stretch) | Teste do caminho de maior risco: merge HTML-delimitado quando regras conflitam | opcional |

**Critério de sucesso por cobaia:**
- `/living-context` produz vault aderente ao spec sem intervenção manual além de respostas a `AskUserQuestion`
- Aceitar hooks → `.claude/settings.json` correto
- 1 mudança trivial + 1 significativa → `/update-context` roteia corretamente
- `/context-status` produz relatório válido
- Encerrar sessão → reabrir → `digest.sh` injeta `activeContext.md` no contexto

---

## 10. Rollout

### 10.1 Single-PR v2.0.0

Todas as ~17 mudanças em um único PR. Plugin pula de v1.x para v2.0.0 cleanly via semver.

**Por quê não phased rollout:** hooks já são opt-in dentro do single-PR (Fase 1 pergunta). Usuário que quer adoção cautelosa simplesmente responde NÃO à pergunta. Single-PR + hook opt-in = funcionalmente equivalente ao 2-stage, sem o custo de 2 changelogs + 2 reviews + período intermediário inconsistente.

**Gate de merge:** todas as 3 cobaias canônicas passam + `code-reviewer` subagent revisa o diff stage.

### 10.2 Seção "Migrando de v1" no README

~10 linhas:

```markdown
## Migrando de v1

A v2 quebra o formato de vault da v1 (clean break). Não há migração
automática. Para um repo com vault v1 existente:

1. Renomeie `context/` → `context-v1-archive/`.
2. Rode `/living-context` para criar o vault v2.
3. Para cada arquivo relevante em `context-v1-archive/`:
   - Conteúdo arquitetural → criar ADR em `context/adrs/NNNN-<slug>.md`
   - Procedimentos passo-a-passo → criar `context/runbooks/<nome>.md`
   - Estado atual / próximas etapas → mover para `context/activeContext.md`
4. Apague `context-v1-archive/` quando estiver satisfeito.
5. Atualize `CLAUDE.md` para remover qualquer referência a `context/01-*/`.
```

Sem skill `/migrate-v1-to-v2` — não há transformação automatizável (v1 não tinha ADRs/runbooks/glossary; conteúdo precisa de classificação humana).

---

## 11. Riscos e questões em aberto

| Risco | Probabilidade | Impacto | Mitigação |
|---|---|---|---|
| Auto-detecção de tipo de projeto na Fase 1 erra | Média | Médio | `AskUserQuestion` sempre permite override manual |
| Merge JSON em `settings.json` corrompe config existente | Baixa | Alto | Backup automático em `.claude/settings.json.bak` antes de qualquer mutação |
| Hook `digest.sh` no Windows nativo trava sessão | Baixa | Médio | Fail-open garante exit 0; README documenta Git Bash como requisito |
| `paths:` frontmatter não funciona em algumas versões do Claude Code | Baixa | Médio | Validar primitiva durante cobaia 1 (dogfood); fallback para `@import` |
| Vault gerado >400 LOC em projeto muito grande | Média | Baixo | `/context-status` flagga invariante violado; usuário particiona |
| Usuário não entende quando rodar `/update-context` | Alta | Médio | Stop hook (opt-in dentro do opt-in) nudges; `/context-status` torna drift visível |

**Questões em aberto (não-bloqueantes para implementação):**

1. **Deveria `/living-context` oferecer Obsidian config** (`.obsidian/` folder) como na v1? Probably yes mas é apêndice — decisão pode ficar para implementação.
2. **`entry-points.md` é estritamente necessário** ou está duplicando o `CONTEXT.md` "Quero/Vou em" table? Resposta provável: gcb-hub usa ambos com funções distintas — `entry-points` é "onde encontrar X no código", `CONTEXT.md` é "qual arquivo do vault ler". Manter separados.
3. **Glossary auto-detection** — extrair identificadores via tree-sitter ou via regex simples? Decisão de implementação; começar com regex sobre `.ts`, `.tsx`, `.js`, `.jsx`, `.py`, `.go`, `.rs`, `.kt`, `.swift`. Padrões: `export class`, `export function`, `export const`, `interface`, `type`, `def `, `class `, `func `, `pub fn`, `public class`. Ignorar `_test.*`, `*.spec.*`, `node_modules/`, `dist/`, `build/`, `.next/`. Top ~30 identificadores por frequência. Definições ficam vazias — usuário preenche.

---

## 12. Prior art

- **gcb-hub** (`/home/marcoslima/Documentos/projetos/gcb-hub`) — substrato A (`.context/`, ADRs numerados, runbooks, glossary, per-task reading-order table, `@import` chains).
- **[Cline Memory Bank](https://docs.cline.bot/prompting/cline-memory-bank)** — `activeContext.md` always-read pattern; 6-file hierarchical taxonomy.
- **[Roo Code Memory Bank](https://github.com/GreatScottyMac/roo-code-memory-bank)** — split decisões ≠ patterns; ADRs como diretório.
- **[Cursor Memory Bank](https://github.com/vanzan01/cursor-memory-bank)** — phased rule loading (~70% redução tokens).
- **[Anthropic Skills repo](https://github.com/anthropics/skills)** — progressive disclosure (3 layers); SKILL.md <500 lines; descriptions "pushy".
- **[Claude Code Hooks Guide](https://code.claude.com/docs/en/hooks-guide)** — fail-open determinism; SessionStart matchers (startup/resume/compact); stdout = injected context.
- **[breferrari/obsidian-mind](https://github.com/breferrari/obsidian-mind)** — health-check pattern, "folders group by purpose, links group by meaning".

---

## 13. Critério de "pronto para implementação"

Este spec está pronto quando:

- [x] Visão arquitetural aprovada (Seção 4)
- [x] Estrutura de pastas aprovada (Seção 5)
- [x] Bloco `CLAUDE.md` aprovado (Seção 6)
- [x] Comportamento das 3 skills aprovado (Seção 7)
- [x] Hooks (digest.sh + stop.sh + fail-open + merge) aprovados (Seção 8)
- [x] Templates / standalone / inventário / cobaias aprovados (Seção 9)
- [x] Rollout single-PR + seção README "Migrando de v1" aprovado (Seção 10)
- [ ] Spec passa pelo `spec-document-reviewer` (próximo passo)
- [ ] Usuário revisa este documento e aprova ou pede ajustes
- [ ] `writing-plans` skill produz o plano de implementação

**Próximo passo após este spec:** invocar `superpowers:writing-plans` para detalhar a ordem de implementação dos ~17 arquivos.
