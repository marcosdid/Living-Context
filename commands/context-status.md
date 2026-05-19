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
