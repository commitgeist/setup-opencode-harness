---
name: loop-engineering
description: >
  Como projetar e operar um loop de agente confiável: padrões de loop
  (prompt chaining com gates, evaluator-optimizer, orchestrator-workers),
  condições de parada, ground truth a cada passo e budget de contexto.
  Invocar ao desenhar fluxos de múltiplos passos ou loops de iteração.
---

# Engenharia de Loop

Um agente em loop sem disciplina é uma forma cara de gerar caos confiante.
Loop bom = passos com **ground truth**, **gates** e **condições de parada**.
(Base: Anthropic, "Building Effective Agents".)

## Workflow vs Agent — escolha consciente

| | Workflow | Agent |
|---|---|---|
| Caminho | fixo, em código | dirigido pelo LLM |
| Previsibilidade | alta | baixa |
| Quando usar | tarefa decompõe em passos conhecidos | escopo aberto, nº de passos imprevisível |

Comece SEMPRE pelo mais simples. Só suba a complexidade quando ela
**comprovadamente** melhora o resultado.

## Padrões de loop (repertório)

### 1. Prompt chaining + gate
Passos fixos com verificação programática entre eles. É o fluxo SDD:
`spec → [gate humano] → plan → [gate] → tasks → implement`.
Use quando a tarefa decompõe em etapas conhecidas.

### 2. Evaluator-optimizer ⭐ (o loop central deste setup)
```
gerar (developer) → avaliar vs AC (evaluator) → refinar → repetir
```
Use quando há **critério de avaliação claro** (os acceptance criteria são esse
critério). O avaliador devolve gaps; o gerador itera.

### 3. Routing
Classifique a entrada e mande para o fluxo certo:
bug trivial → fast-track; feature → fluxo completo; pergunta → read-only.

### 4. Orchestrator-workers
Um agente decompõe e delega a sub-agentes. Use quando o nº de subtarefas
só é conhecido em runtime.

## Condições de parada (NUNCA loop infinito)

Todo loop precisa de uma saída explícita:

- **Sucesso**: todos os AC = PASS e validadores verdes → para.
- **Limite de iterações**: ex. 3 rodadas sem convergir → escala para humano.
- **Sem progresso**: mesmo gap se repete → o problema é a spec/escopo, não
  mais uma tentativa.
- **Erro irrecuperável**: dependência ausente, ambiguidade na spec → para e pergunta.

> Se não converge em poucas rodadas, a causa quase sempre é a SPEC, não o
> código. Isso é decisão humana.

## Ground truth a cada passo

O agente deve agir sobre o **resultado real do ambiente**, não sobre o que ele
"acha" que aconteceu:
- rodou teste? leia o output, não presuma verde.
- escreveu arquivo? o gate do harness confirma (ou bloqueia).
- a fase do loop vive em `.opencode/harness/state/current.json`, fora do
  contexto volátil do LLM.

## Budget de contexto (loops longos)

- Carregue só o necessário: skills sob demanda, não tudo no AGENTS.md.
- A compactação de contexto faz o agente "esquecer" a fase — o plugin
  `loop-state` re-injeta `{phase, spec}` na compactação. Confie no state file,
  não na memória da sessão.
- Um artefato (spec/plan/tasks) é melhor "memória" que um histórico longo:
  é relido a cada passo e está sempre atualizado.

## Checklist de um loop saudável

- [ ] Cada passo tem um gate ou uma verificação observável.
- [ ] Existe uma condição de parada de sucesso E uma de falha.
- [ ] O limite de iterações está definido (ex.: 3).
- [ ] O ground truth vem do ambiente, não da narrativa do agente.
- [ ] O estado do loop persiste fora do contexto da sessão.
