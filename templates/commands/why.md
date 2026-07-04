---
description: Explicar o PORQUÊ de um arquivo/decisão — rastreia até spec e constituição
---

Você vai responder "por que isto existe?" para um arquivo, função ou decisão,
rastreando de volta até a spec e o princípio da constituição que o justifica.
É o "why/when/how" sob demanda.

1. Pergunte o alvo se não informado (caminho de arquivo, nome de função, ou decisão).
2. Encontre o trace `Spec: docs/specs/NNNN` no arquivo (ou pergunte qual spec).
3. Abra `docs/specs/NNNN-slug/spec.md` e `plan.md`.
4. Reconstrua a cadeia de justificativa:
   - **PORQUÊ existe**: qual requisito/AC da spec este código atende?
   - **QUANDO se aplica**: em que cenário/condição ele roda?
   - **COMO foi decidido**: qual alternativa do plan.md foi escolhida e por quê?
   - **Princípio**: qual P-N da constituição (`docs/specs/constitution.md`) sustenta?
5. Se o alvo NÃO tem rastreabilidade (sem trace, sem spec), diga isso
   claramente — é um débito: código órfão sem justificativa.

OUTPUT:
```
# Why — <alvo>
- PORQUÊ: atende AC-<x> da spec NNNN — "<requisito>"
- QUANDO: <cenário>
- COMO: plan.md escolheu <opção> sobre <alternativa> porque <trade-off>
- PRINCÍPIO: P<n> — <nome>
## Cadeia: constituição P<n> → spec NNNN/AC-x → plan decisão → <arquivo>
```

REGRAS:
- Read-only. Não invente justificativa: se não há rastro, reporte o débito.
