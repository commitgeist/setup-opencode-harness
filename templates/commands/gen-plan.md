---
description: Gerar plan.md (plano técnico) a partir de uma spec aprovada
---

Você vai gerar o plano técnico de uma spec. Siga os passos:

1. Pergunte qual spec (número NNNN) se não foi informado. Liste
   `docs/specs/[0-9]*` para ajudar o usuário a escolher.
2. Abra `docs/specs/NNNN-slug/spec.md` e leia COMPLETO.
3. **GATE**: confira o Status.
   - Se for `Approved` → prossiga.
   - Se for `Draft` → PARE e avise: "A spec NNNN ainda está em Draft.
     Revise e aprove (Status = Approved) antes de gerar o plano."
4. Inspecione o código existente (read-only) relevante para a feature.
5. Acione o raciocínio do @planner para preencher
   `docs/specs/NNNN-slug/plan.md`:
   - Decisão técnica + ao menos 2 alternativas com trade-offs
   - Arquivos/módulos afetados, dependências, mudanças de schema
   - Impacto em NFRs (performance, segurança, observabilidade, rollback)
   - Mapeamento: cada acceptance criterion → como será atendido
6. Status do plan.md = `Draft | <hoje>`.
7. PARE e avise: "Plano em Draft. Aprove o plan.md (Status Approved)
   e rode /gen-tasks para a quebra em tarefas."

NÃO escreva código. NÃO gere tasks.md neste command (use /gen-tasks).
