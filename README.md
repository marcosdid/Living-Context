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

- **`SessionStart`** + **`PreCompact`**: rodam `digest.sh` que imprime `activeContext.md`, últimas 15 linhas do changelog, e `git status` — output vai pro contexto do Claude.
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
