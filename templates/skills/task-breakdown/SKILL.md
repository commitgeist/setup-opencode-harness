---
name: task-breakdown
description: >
  Como quebrar um plano técnico aprovado em tarefas pequenas, ordenadas e
  testáveis (tasks.md). Cada task rastreia para um acceptance criterion e
  tem um teste. Invocar ao gerar ou revisar tasks.md.
---

# Quebra em Tarefas (SDD)

As tasks transformam o `plan.md` em uma lista de execução. Boa quebra =
implementação previsível, testável e revisável.

## Princípios

### 1. Pequena e atômica
Uma task deve caber em uma sessão de foco. Se você não consegue descrever o
teste dela em uma frase, ela é grande demais — divida.

```
❌ T1 — Implementar o módulo de pagamento
✅ T1 — Criar tipo Payment e validação de input (Zod) — cobre AC-1
✅ T2 — Implementar PaymentService.charge() com gateway — cobre AC-1, AC-2
✅ T3 — Tratar cartão recusado (error case) — cobre AC-2
```

### 2. Ordenada por dependência
Comece pelo que não depende de nada. Ordem típica:

```
types/contratos → lógica de domínio → integração/IO → wiring/rota → testes e2e
```

### 3. Rastreável
Cada task aponta:
- **Cobre**: qual(is) acceptance criterion (AC-x)
- **Arquivos**: o que vai tocar
- **Teste**: o teste que prova a task

### 4. Testável isoladamente
Ao concluir uma task, deve ser possível rodar um teste e vê-lo verde.
Tasks que só "fazem sentido juntas" provavelmente são uma só.

## Estrutura recomendada

```markdown
- [ ] **T2 — Implementar PaymentService.charge()**
  - Cobre: AC-1, AC-2
  - Arquivos: `src/payment/service.ts`
  - Teste: `tests/payment/service.spec.ts` — cobra cartão válido e recusado
  - Notas: depende de T1 (tipo Payment)
```

## Cobertura total dos acceptance criteria

Regra de ouro: **some os AC cobertos por todas as tasks — tem que dar o
conjunto completo da spec**. Um AC sem task = funcionalidade que ninguém vai
implementar.

| AC | Coberto por |
|---|---|
| AC-1 | T1, T2 |
| AC-2 | T2, T3 |
| AC-3 | T4 |

## Granularidade — regra prática

- Task que toca > 3 arquivos → provavelmente são várias tasks.
- Task sem teste associado → não é uma task SDD (acrescente o teste ou junte a outra).
- Última task sempre é a validação: `/validate-all` + `@reviewer`.

## Checklist antes de finalizar tasks.md

- [ ] Tarefas ordenadas por dependência
- [ ] Cada task referencia AC-x e arquivos
- [ ] Cada task tem um teste
- [ ] Todos os acceptance criteria da spec aparecem em alguma task
- [ ] Existe uma task final de validação + review
