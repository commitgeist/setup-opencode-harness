---
description: Criar uma nova spec (pasta NNNN-slug) a partir do template SDD
---

Você vai criar uma nova spec. Siga EXATAMENTE estes passos:

1. Liste os diretórios `docs/specs/[0-9]*` e identifique o maior número
   existente. O novo número é o maior + 1, formatado com 4 dígitos e
   zeros à esquerda (se não houver nenhum, comece em 0001).
2. Pergunte ao usuário o título da feature (se ele já não informou).
3. Converta o título para slug kebab-case minúsculo sem acentos
   (ex: "Exportar relatório em PDF" → "exportar-relatorio-pdf").
4. Crie a pasta `docs/specs/<NNNN>-<slug>/` copiando os três arquivos de
   `docs/specs/TEMPLATE/`: `spec.md`, `plan.md`, `tasks.md`.
5. No `spec.md`, substitua "SPEC-NNNN" pelo número real e o título.
   Preencha o Status com `Draft | <data de hoje em YYYY-MM-DD>`.
6. Informe o path criado e PARE. Não preencha o conteúdo da spec —
   isso é trabalho do @spec-author com o contexto da feature.

Ao final, oriente: "Agora use @spec-author para preencher a spec.md.
Quando ela estiver pronta, revise e mude o Status para Approved."
