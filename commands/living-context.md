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
