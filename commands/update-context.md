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
