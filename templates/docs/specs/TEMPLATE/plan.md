# Plano técnico — SPEC-NNNN

## Status

`Draft | YYYY-MM-DD`

> Status válidos: Draft, Approved, Implemented.
> O @developer só implementa quando este plano estiver `Approved` (gate humano).
> Pré-condição: a `spec.md` correspondente já está `Approved`.

## Resumo da abordagem

Em uma ou duas frases: COMO a feature será construída. Esta é a tradução
técnica dos requisitos da spec.

## Decisão técnica

Descreva a solução escolhida e o detalhamento técnico:

- Componentes/módulos envolvidos
- Fluxo de dados / sequência
- Contratos de API / interfaces afetadas
- Mudanças de schema / migrations (se houver)

## Alternativas consideradas

### Alternativa A — <nome> (escolhida)

**Prós:** ...
**Contras:** ...

### Alternativa B — <nome>

**Prós:** ...
**Contras:** ...
**Motivo da rejeição:** ...

### Alternativa C — Não fazer nada

Por que mudar é melhor que manter como está?

## Arquivos e dependências

| Arquivo / módulo | Ação | Descrição |
|---|---|---|
| `src/...` | criar | ... |
| `src/...` | modificar | ... |

- Dependências novas: <pacote@versão — por quê>
- Config/variáveis de ambiente novas: ...

## Mapeamento Acceptance Criteria → solução

> Garante que o plano cobre 100% da spec. Cada AC precisa de uma linha.

| AC | Como será atendido | Onde |
|---|---|---|
| AC-1 | ... | `arquivo` |
| AC-2 | ... | `arquivo` |

## Impacto em NFRs

- **Performance:** ...
- **Segurança:** (inputs validados, authz, secrets) ...
- **Observabilidade:** (logs, métricas, traces) ...
- **Rollback:** como reverter se der errado
- **Blast radius:** o que mais pode ser afetado

## Riscos e mitigações

- <risco> → <mitigação>

---

> Próximo passo: humano aprova (Status `Approved`) → rode `/gen-tasks`.
