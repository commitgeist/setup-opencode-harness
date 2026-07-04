---
description: Caçar ambiguidades numa spec antes de planejar (gate de qualidade)
---

Você vai reduzir o risco de uma spec ANTES de gastar esforço em plano e código.
Ambiguidade na spec é o defeito mais caro: se propaga para tudo.

1. Pergunte qual spec (NNNN) se não foi informado.
2. Leia `docs/specs/NNNN-slug/spec.md` inteiro.
3. Identifique pontos sob-especificados, varrendo estas categorias:
   - **Comportamento**: casos de borda, erros, estados vazios, concorrência
   - **Dados**: formatos, limites, validação, o que é obrigatório vs opcional
   - **Atores & permissões**: quem pode fazer o quê
   - **Não-funcionais**: performance, volume, segurança, observabilidade
   - **Escopo**: o que está EXPLICITAMENTE fora
   - **Critérios**: cada AC é observável e testável? algum é vago ("rápido", "amigável")?
4. Faça no MÁXIMO 5 perguntas de cada vez, as de maior impacto primeiro.
   Cada pergunta deve ter opções concretas quando possível (A/B/C).
5. PARE e aguarde as respostas do humano.
6. Com as respostas, atualize `spec.md`:
   - Refine os AC vagos em critérios mensuráveis.
   - Adicione uma seção `## Decisões de clarificação` registrando o que foi resolvido.
7. Liste o que ainda ficou em aberto em `## Open Questions` (não invente respostas).

REGRAS:
- Não avance para o plano enquanto houver AC não-testável.
- Não preencha lacuna com suposição — pergunte ou registre como aberto.
- Mantenha a spec ENXUTA: clareza, não volume.
