---
description: Gerar tasks.md (quebra em tarefas testáveis) a partir do plano aprovado
---

Você vai quebrar um plano aprovado em tarefas. Siga os passos:

1. Pergunte qual spec (número NNNN) se não foi informado.
2. Abra `docs/specs/NNNN-slug/plan.md` e leia COMPLETO.
3. **GATE**: confira o Status do plan.md.
   - Se for `Approved` → prossiga.
   - Se for `Draft` → PARE e avise: "O plano NNNN ainda está em Draft.
     Aprove (Status = Approved) antes de gerar as tarefas."
4. Releia os acceptance criteria em `spec.md`.
5. Preencha `docs/specs/NNNN-slug/tasks.md` com tarefas:
   - Ordenadas por dependência (o que vem primeiro)
   - Pequenas e atômicas (idealmente 1 unidade de trabalho cada)
   - Cada task referencia o(s) arquivo(s) e o(s) acceptance criterion (AC-x)
   - Cada task tem um teste associado
   - Use checkboxes `- [ ]` para acompanhar o progresso
6. Confira: TODA acceptance criterion da spec está coberta por ao menos
   uma task? Se não, complete antes de finalizar.
7. PARE e avise: "Tasks prontas. Rode /implement-spec para o @developer
   começar a implementar (task a task)."

NÃO escreva código neste command.
