---
name: spec-writing
description: >
  Como escrever boas especificações (Spec-Driven Development): requisitos
  claros, escopo delimitado e acceptance criteria testáveis no formato
  Given/When/Then. Invocar ao redigir ou revisar uma spec.md.
---

# Escrita de Specs (SDD)

A spec responde **o quê** e **por quê** — nunca o **como**. Ela é o contrato
entre quem pede e quem constrói, e a base de onde os testes nascem.

## Anatomia de uma boa spec

1. **Contexto/problema** — a dor do usuário/negócio, não a solução.
2. **Goal** — o resultado esperado, em 1-2 frases.
3. **Escopo + Non-Goals** — o que está dentro e, explicitamente, o que está fora.
4. **Requisitos** — funcionais (RF) e não-funcionais (RNF).
5. **Acceptance Criteria** — o contrato de aceite, testável.

## Acceptance Criteria — o coração da spec

### Formato Given / When / Then

```
AC-1 — Dado <estado inicial>,
       quando <ação do usuário/sistema>,
       então <resultado observável>.
```

### Exemplos

```
✅ BOM
AC-1 — Dado um usuário autenticado com carrinho não-vazio,
       quando ele confirma o pagamento com cartão válido,
       então o pedido muda para "pago" e ele recebe e-mail de confirmação.

AC-2 — Dado um cartão recusado pelo gateway,
       quando o pagamento é tentado,
       então o pedido permanece "pendente" e a mensagem "pagamento recusado"
       é exibida (nenhuma cobrança registrada).
```

```
❌ RUIM (não testável / vaza implementação)
- "O checkout deve ser rápido."            → quão rápido? como medir?
- "Usar Redis para cache do carrinho."     → isso é decisão técnica (plan.md)
- "Funcionar bem."                          → não é observável
```

### Regras de qualidade

- **Observável**: troque adjetivos por números. "Rápido" → "p95 < 200ms a 100 req/s".
- **Cobre 3 famílias**: happy path, edge cases, error cases.
- **Atômico**: um critério, um comportamento. Critério com "e/ou" geralmente são dois.
- **Independente de solução**: descreve resultado, não mecanismo.

## Delimitando escopo (Non-Goals)

O Non-Goals previne scope creep e alinha expectativa. Exemplos:

```
Non-Goals desta spec:
- Não cobre pagamento via PIX (será a SPEC-0012).
- Não cobre reembolso (fora do escopo de checkout).
```

## Checklist antes de marcar a spec como pronta para aprovação

- [ ] Problema descrito sem mencionar solução técnica
- [ ] Goal claro em 1-2 frases
- [ ] In-Scope e Non-Goals explícitos
- [ ] Todo requisito tem um acceptance criterion correspondente
- [ ] Cada AC é observável e testável (Given/When/Then)
- [ ] Happy path, edge cases e error cases cobertos
- [ ] Questões em aberto listadas (ou nenhuma)
- [ ] Nenhuma decisão de framework/biblioteca/arquitetura vazou

## Pegadinhas comuns

- Escrever a solução disfarçada de requisito ("o sistema deve usar uma fila").
- AC genérico demais ("deve validar o input") — valide O QUÊ e retorne O QUÊ.
- Esquecer os error cases — metade dos bugs mora neles.
- Spec gigante: se tem mais de ~7 acceptance criteria, considere dividir em duas specs.
