---
description: Implementar a próxima tarefa pendente de uma spec (fluxo @developer)
---

Você vai implementar a partir de uma spec aprovada. Siga os passos:

1. Pergunte qual spec (número NNNN) se não foi informado.
2. Abra a pasta `docs/specs/NNNN-slug/` e leia os três arquivos.
3. **GATES** (não prossiga sem passar):
   - `spec.md` Status = `Approved`? Se não → PARE: "Spec não aprovada."
   - `plan.md` Status = `Approved`? Se não → PARE: "Plano não aprovado."
4. Em `tasks.md`, encontre a PRIMEIRA task não marcada (`- [ ]`).
   Se todas estiverem `[x]`, avise que a spec está implementada e PARE.
5. Leia os arquivos que essa task vai tocar (entenda o contexto atual).
6. Apresente o plano da task no formato:
   ```
   ## Task <N>: <título>
   Cobre: AC-<x>, AC-<y>
   1. <arquivo> — <o que muda>
   ## Testes
   - <teste>
   ## Riscos
   - ...
   Posso prosseguir?
   ```
7. PARE e aguarde confirmação do humano. NÃO use nenhuma tool antes disso.
8. Após aprovação, implemente:
   - Ordem: types → lógica → testes
   - Todo arquivo de produção novo recebe o comentário de rastreio no topo:
     `Spec: docs/specs/NNNN-slug`
   - Rode lint, type-check e os testes afetados
9. Marque a task como concluída `[x]` em tasks.md.
10. Sugira: "Rode @evaluator para medir os acceptance criteria (loop)."

LOOP (evaluator-optimizer):
- Depois de implementar, o @evaluator dá veredito binário por AC.
- Se ITERAR: corrija os gaps apontados e reavalie (mais uma rodada).
- Se ESCALAR (mesmo gap após 3 rodadas, ou spec errada): PARE e chame o humano.
- Se APROVADO: rode /validate-all e siga para o PR.

REGRAS:
- Uma task por vez. Não adiante tasks futuras sem nova confirmação.
- Se a spec/plano se mostrar incompleto, PARE e reporte — não improvise.
- Os gates do harness rodam automaticamente: se você for bloqueado ao escrever,
  leia a mensagem do check — ela diz exatamente o que falta.
