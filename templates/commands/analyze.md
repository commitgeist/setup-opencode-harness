---
description: Análise de consistência cruzada spec ↔ plan ↔ tasks ↔ código (audit)
---

Você vai rodar uma auditoria de consistência entre os artefatos de uma spec.
É read-only: reporta, não corrige.

1. Pergunte qual spec (NNNN) se não foi informado (sem arg = todas).
2. Rode os checks AUDIT do harness e capture a saída:
   - `bash .opencode/harness/checks/50-ac-coverage.sh NNNN`
   - `bash .opencode/harness/checks/60-task-has-test.sh NNNN`
3. Leia `spec.md`, `plan.md`, `tasks.md` da spec e cruze:
   - **AC → tasks**: todo AC-N tem ao menos uma task? (gap = AC órfão)
   - **plano → tasks**: toda decisão do plano virou task? sobra task sem plano?
   - **tasks → código**: tasks marcadas `[x]` têm arquivo correspondente no diff/repo?
   - **código → spec**: arquivos de produção têm o trace `Spec: docs/specs/NNNN`?
   - **duplicação/conflito**: requisitos que se contradizem entre artefatos
4. Classifique cada achado: BLOQUEADOR (gap de cobertura) | AVISO | INFO.

OUTPUT (formato fixo):
```
# Analyze — Spec NNNN
## Matriz de cobertura
| AC | Task(s) | Teste | Código | Status |
|----|---------|-------|--------|--------|
| AC-1 | T1,T2 | ✅ | ✅ | ok |
| AC-2 | — | ❌ | ❌ | BLOQUEADOR: AC órfão |
## Checks do harness
- ac-coverage: <saída>
- task-has-test: <saída>
## Achados
### BLOQUEADORES
### AVISOS
## Veredito: consistente? Sim/Não + o que resolver antes de implementar
```

REGRAS:
- AC sem task ou sem teste = BLOQUEADOR.
- Não modifique artefatos; aponte o gap e o command que resolve (/gen-tasks, /clarify).
