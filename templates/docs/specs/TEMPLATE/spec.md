# SPEC-NNNN: Título da feature

## Status

`Draft | YYYY-MM-DD`

> Status válidos: Draft, Approved, Implemented, Superseded, Archived
> Ao mudar status, manter a data: `Approved | 2026-06-15`
> A spec só avança para o @planner quando o Status for `Approved` (gate humano).

## Contexto e problema

Descreva o problema do ponto de vista de NEGÓCIO/USUÁRIO. O QUÊ e o PORQUÊ —
nunca o COMO (decisão técnica é do plan.md).

- Quem é afetado (usuário, persona, sistema consumidor)?
- Qual a dor atual ou a oportunidade?
- Por que resolver isso agora?

## Objetivo (Goal)

Uma ou duas frases: qual é o resultado esperado quando esta spec estiver
implementada?

## Escopo

### Dentro do escopo (In-Scope)

- O que ESTA spec entrega.

### Fora do escopo (Non-Goals)

- O que ESTA spec NÃO entrega (evita scope creep).
- Itens explicitamente adiados para outra spec.

## Requisitos

### Funcionais

- RF-1: <o sistema deve ...>
- RF-2: ...

### Não-funcionais (NFR)

- RNF-1: performance (ex: p95 < 200ms a 100 req/s)
- RNF-2: segurança (ex: dados em trânsito via TLS; PII mascarada em logs)
- RNF-3: observabilidade / disponibilidade / custo (quando aplicável)

## Acceptance Criteria

> O CONTRATO de aceite. Cada critério é TESTÁVEL e vira pelo menos um teste.
> Prefira o formato Given / When / Then.

- **AC-1** — Dado <contexto>, quando <ação>, então <resultado observável>.
- **AC-2** — Dado <contexto>, quando <ação>, então <resultado observável>.
- **AC-3** — (edge case) ...
- **AC-4** — (error case) ...

## Dependências e premissas

- Depende de: <outra spec, serviço, dado, integração>
- Premissas assumidas (e que precisam ser verdadeiras)

## Questões em aberto

- [ ] <pergunta que precisa de resposta antes de aprovar a spec>

---

> Próximo passo: humano revisa, ajusta e muda o Status para `Approved`.
> Depois, @planner gera o `plan.md`.
