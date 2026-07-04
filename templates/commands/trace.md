---
description: Matriz de rastreabilidade — spec → AC → task → código → teste
---

Você vai construir a matriz de rastreabilidade de uma spec: a prova de que
toda linha de código existe por um motivo, e todo requisito virou código.

1. Pergunte qual spec (NNNN) se não foi informado.
2. Leia `docs/specs/NNNN-slug/{spec.md,plan.md,tasks.md}`.
3. Extraia os `AC-N` da spec.
4. Para cada AC, encontre:
   - a(s) task(s) que o cobrem (referência ao AC em tasks.md)
   - o(s) arquivo(s) de produção que o implementam (`grep` por `Spec: docs/specs/NNNN`)
   - o(s) teste(s) que o verificam
5. Faça também o caminho inverso: liste arquivos de produção com trace para
   esta spec que NÃO mapeiam para nenhum AC (código sem requisito).

OUTPUT (formato fixo):
```
# Trace — Spec NNNN
## Requisito → implementação
| AC | Task | Arquivo(s) | Teste(s) | Completo? |
|----|------|-----------|----------|-----------|
| AC-1 | T1 | src/x.ts | x.test.ts | ✅ |
| AC-2 | T2 | — | — | ❌ falta código+teste |
## Código sem requisito (trace órfão)
- src/y.ts: rastreia AC-9 que não existe na spec
## Resumo: N/M AC totalmente rastreados
```

REGRAS:
- Read-only. Esta é a fonte de verdade para o review e o PR.
- Use o trace `Spec: docs/specs/NNNN` nos arquivos como âncora.
