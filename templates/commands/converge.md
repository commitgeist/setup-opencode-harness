---
description: Convergir código existente para a spec — gera tasks do que falta (brownfield)
---

Você vai medir a distância entre o que a spec pede e o que o código já faz,
e transformar o delta em NOVAS tasks. É o loop para código existente
(brownfield): em vez de implementar do zero, converge o que falta.

1. Pergunte qual spec (NNNN) se não foi informado.
2. GATES:
   - `spec.md` Status = `Approved`? Se não → PARE: "Spec não aprovada."
3. Rode o @evaluator (ou faça a avaliação) contra os acceptance criteria:
   para cada AC-N, ele está PASS ou FAIL no código atual?
4. Para cada AC = FAIL, gere uma task nova e acrescente em `tasks.md`:
   ```
   - [ ] T<n>: <ação> — Cobre AC-<x> | Arquivos: <…> | Teste: <…>
   ```
5. Não remova tasks já feitas; apenas ADICIONE o delta.
6. Apresente o resumo do delta e PARE — implementação é com /implement-spec.

OUTPUT:
```
# Converge — Spec NNNN
## Estado atual por AC
| AC | Atual | Gap |
|----|-------|-----|
| AC-1 | PASS | — |
| AC-3 | FAIL | sem validação de input |
## Novas tasks geradas
- T7: … (AC-3)
## Próximo passo: /implement-spec NNNN
```

REGRAS:
- Não implemente aqui; só gere o delta de tasks.
- Se o gap revela que a spec está errada, PARE e sugira atualizar a spec.
- Respeite a stop condition: se nada falha, avise "spec já convergida".
