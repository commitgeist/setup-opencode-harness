---
description: Estado do harness — fase do loop, checks registrados e gates ativos
---

Você vai mostrar o painel do harness: em que fase o loop está e quais regras
estão sendo impostas. Read-only.

1. Leia `.opencode/harness/state/current.json` (se existir):
   - fase atual do loop e spec ativa.
   - Se não existir: "loop em idle, nenhuma spec ativa".
2. Leia `.opencode/harness/registry.json` e liste os checks:
   - separados por modo: GATE (bloqueiam tools) vs AUDIT (rodam sob demanda).
   - mostre id, enabled, prioridade, em quais tools agem (`on`).
3. Rode os checks AUDIT no estado atual e mostre o resultado:
   - `bash .opencode/harness/checks/50-ac-coverage.sh`
   - `bash .opencode/harness/checks/60-task-has-test.sh`

OUTPUT (formato fixo):
```
# Harness Status
## Loop
- fase: <spec|plan|tasks|implement|review|idle>
- spec ativa: docs/specs/NNNN-slug (ou —)
## Gates ativos (bloqueiam tool calls)
| id | prioridade | on | enabled |
|----|-----------|----|---------|
| spec-exists | 10 | write,create | ✅ |
## Audits (rodam em /analyze, /validate-all, CI)
| id | enabled |
|----|---------|
| ac-coverage | ✅ |
## Resultado dos audits agora
- ac-coverage: <saída resumida>
- task-has-test: <saída resumida>
```

REGRAS:
- Read-only. Para mudar o que é imposto, edite `registry.json` (não aqui).
- Aponte: "para adicionar uma regra, veja .opencode/harness/README.md".
