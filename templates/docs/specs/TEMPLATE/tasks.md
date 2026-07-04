# Tarefas — SPEC-NNNN

> Quebra executável do `plan.md` aprovado. Tarefas pequenas, ordenadas
> por dependência. Cada uma referencia os acceptance criteria que cobre
> e tem um teste associado. O @developer marca `[x]` ao concluir cada uma.

## Progresso

- Total: N tarefas
- Concluídas: 0

## Tarefas

- [ ] **T1 — <título curto>**
  - Cobre: AC-1
  - Arquivos: `src/...`
  - Teste: `tests/...` — <o que valida>
  - Notas: <pré-requisito, ordem, cuidado>

- [ ] **T2 — <título curto>**
  - Cobre: AC-2, AC-3
  - Arquivos: `src/...`
  - Teste: `tests/...`

- [ ] **T3 — <título curto>**
  - Cobre: AC-4 (error case)
  - Arquivos: `src/...`
  - Teste: `tests/...`

- [ ] **T-final — Validação completa**
  - Rodar `/validate-all` (lint + type-check + testes)
  - Confirmar que TODOS os acceptance criteria têm teste verde
  - Rodar `@reviewer` para validar a implementação vs spec

## Regras

- Uma tarefa por vez. Não adiantar tarefas futuras sem nova confirmação.
- Se uma tarefa revelar que o plano está incompleto: PARAR e atualizar o
  `plan.md` (com nova aprovação) antes de continuar.
