# Specs — Spec-Driven Development (SDD)

Este diretório é a **fonte da verdade** do projeto. Cada feature não-trivial
tem uma spec, e nenhum código é escrito sem uma spec aprovada que o justifique.

## Estrutura

```
docs/specs/
├── README.md              # este arquivo
├── constitution.md        # princípios invioláveis do projeto (lidos por todos)
├── TEMPLATE/              # modelo copiado para cada nova spec
│   ├── spec.md            # o QUÊ e o PORQUÊ (requisitos + acceptance criteria)
│   ├── plan.md            # o COMO (decisão técnica, trade-offs)
│   └── tasks.md           # passos ordenados e testáveis
└── NNNN-titulo-slug/      # uma pasta por feature
    ├── spec.md
    ├── plan.md
    └── tasks.md
```

## Numeração

Sequencial, 4 dígitos com zeros à esquerda: `0001`, `0002`, ...
Slug em kebab-case minúsculo: `0007-exportar-relatorio-pdf/`.

## O fluxo SDD

```
┌────────────┐   ┌──────────┐   ┌────────────┐   ┌──────────┐   ┌────────────┐   ┌────────┐
│ 1. SPEC    │──▶│ 2. HUMANO│──▶│ 3. PLAN +  │──▶│ 4. HUMANO│──▶│ 5.IMPLEMENT│──▶│6.REVIEW│
│ @spec-     │   │ aprova   │   │   TASKS    │   │ aprova   │   │ @developer │   │@reviewer│
│ author     │   │ a spec   │   │ @planner   │   │ o plano  │   │ task a task│   │ vs spec│
└────────────┘   └──────────┘   └────────────┘   └──────────┘   └────────────┘   └────────┘
```

1. **/new-spec** → cria a pasta e o `spec.md` em `Draft`. `@spec-author` preenche.
2. **Humano aprova** → muda `spec.md` Status para `Approved`.
3. **/gen-plan** → `@planner` escreve `plan.md` em `Draft`.
4. **Humano aprova** → muda `plan.md` Status para `Approved`. **/gen-tasks** gera `tasks.md`.
5. **/implement-spec** → `@developer` implementa uma task por vez, com testes.
6. **@reviewer** valida a implementação contra os acceptance criteria → PR.

`/spec-status` mostra o estado de todas as specs a qualquer momento.

## Ciclo de vida do Status

```
Draft ──▶ Approved ──▶ Implemented ──▶ Archived/Superseded
```

- **Draft**: escrito pelo agente, aguardando review humano.
- **Approved**: humano aprovou — destrava a próxima etapa.
- **Implemented**: todas as tasks concluídas e testes verdes.
- **Superseded**: substituída por uma spec mais nova (linkar no header).
- **Archived**: abandonada ou revertida.

## Spec leve (fast-track)

Mudança trivial (bug fix com causa clara, ajuste de config, < 50 linhas)
pode usar uma spec mínima: só `spec.md` com Contexto + Acceptance Criteria,
pular `plan.md`, ir direto às `tasks.md`. **Mas SEMPRE existe uma spec** —
é ela que dá rastreabilidade ao commit (`[spec: NNNN]`).

## Por que SDD?

- **Intenção antes de código**: o time alinha o "o quê" antes de gastar esforço no "como".
- **Rastreabilidade**: todo commit e todo arquivo aponta para a spec que o motivou.
- **Testes derivados**: acceptance criteria viram testes — cobertura por design.
- **Gates humanos**: o agente nunca avança de etapa sem aprovação explícita.

> Conceitos detalhados (Spec, Plan, Tasks, Constitution, Acceptance Criteria)
> em [`docs/CONCEPTS.md`](../CONCEPTS.md).
