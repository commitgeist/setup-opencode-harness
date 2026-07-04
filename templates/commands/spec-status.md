---
description: Mostrar o estado (Status) de todas as specs do projeto
---

Você vai gerar um panorama das specs. Siga os passos:

1. Liste os diretórios em `docs/specs/` que casam com `[0-9][0-9][0-9][0-9]-*`.
2. Para cada spec, leia o campo `## Status` (primeira linha de status) de:
   - `spec.md`
   - `plan.md`
   - `tasks.md` (conte tasks: total e marcadas `[x]`)
3. Monte uma tabela:

```
# Status das specs
| Spec | Título | spec.md | plan.md | Tasks | 
|------|--------|---------|---------|-------|
| 0001 | <título> | Approved | Approved | 4/6 |
| 0002 | <título> | Draft | — | 0/0 |
```

4. Abaixo da tabela, destaque:
   - Specs em `Draft` aguardando aprovação humana
   - Specs aprovadas mas sem plano
   - Specs com tasks pendentes (em implementação)
   - Specs concluídas (todas as tasks `[x]`)

5. Sugira o próximo passo lógico para a spec mais avançada que ainda
   não terminou (ex: "Spec 0001: rode /implement-spec para a task 5").

Este command é READ-ONLY: não modifica nenhum arquivo.
