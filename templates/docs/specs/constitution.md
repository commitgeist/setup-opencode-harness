# Constituição do projeto

> Os princípios invioláveis deste projeto. Lidos por TODOS os agentes antes
> de escrever specs, planos ou código. Uma spec ou plano que viole a
> constituição NÃO pode ser aprovado.
>
> Esta é a parte "expansível" do SDD: comece com o mínimo abaixo e adicione
> os princípios que o seu time considera não-negociáveis. Mantenha CURTO —
> princípios, não documentação.

## Princípios

### P1 — Sem spec, sem código

Toda mudança não-trivial nasce de uma spec aprovada. Código de produção
rastreia para `docs/specs/NNNN-...`. Sem essa rastreabilidade, não entra.

### P2 — Acceptance criteria são testáveis

Todo requisito vira um critério observável, e todo critério vira ao menos
um teste. "Funciona na minha máquina" não é critério.

### P3 — Gates humanos são obrigatórios

O agente nunca avança de etapa (spec → plano → implementação) sem aprovação
explícita de um humano. O agente propõe; o humano decide.

### P4 — Segurança por padrão

Inputs validados na fronteira. Secrets nunca hardcoded, nunca em logs,
nunca commitados. OWASP Top 10 é piso, não teto.

### P5 — Simplicidade primeiro

A solução mais simples que atende os acceptance criteria vence. Abstração
só quando justificada por necessidade real, não por antecipação.

### P6 — Mudança pequena, PR pequeno

1 spec = 1 PR sempre que possível. Mudanças grandes viram várias specs.

---

## Como evoluir esta constituição

- Adicione um princípio quando um padrão se mostrar recorrente e importante.
- Remova/edite quando um princípio deixar de fazer sentido (com PR e revisão).
- Numere os princípios (P1, P2, ...) para poder referenciá-los em specs e reviews.
