# Conceitos — Harness + Loop Engineering

> Este setup pega o Spec-Driven Development e adiciona duas coisas que mudam
> o jogo: um **harness determinístico** (regras impostas por máquina) e
> **engenharia de loop** (fluxos de iteração com condições de parada).
> Aqui está o "porquê / quando / como".

---

## Por que usar

Setups de agente normais documentam o processo em prosa e **torcem** para o
agente seguir. Funciona até não funcionar: o modelo esquece, o humano não
percebe, e a regra é violada em silêncio. Quanto maior o projeto e mais longo
o loop, pior.

O harness troca confiança por **imposição**:

- Cada regra verificável vira um **check** (script com exit code).
- O plugin roda os checks **antes** de cada ação do agente e **bloqueia** o
  que falha — não é sugestão, é gate.
- A MESMA lista de checks roda no agente, no `/validate-all` e na CI: uma
  fonte de verdade, três pontos de cobrança.

E a **engenharia de loop** garante que iteração não vire loop infinito:
todo loop tem ground truth a cada passo e condição de parada explícita.

## Quando usar

| Use o harness quando… | Talvez não precise quando… |
|---|---|
| O time é >1 pessoa e precisa de consistência | É um script de uso único, descartável |
| O projeto vai crescer / viver muito tempo | Protótipo throwaway de algumas horas |
| Há regras não-negociáveis (segurança, rastreabilidade) | Exploração livre sem requisitos |
| Você roda loops de iteração (gera→avalia→refina) | Tarefa de um passo só |
| Quer que CI e agente cobrem a MESMA coisa | Não há CI nem processo a impor |

Regra prática: **comece simples**. Ligue só os gates que doem quando violados;
promova `audit` → `gate` conforme a confiança. Complexidade só quando melhora
o resultado de forma comprovada.

## Como usar (fluxo)

```
/new-spec → /clarify → (humano aprova) → /gen-plan → /gen-tasks
   → /analyze → /implement-spec → @evaluator (loop) → /validate-all → PR
        ↑ gates do harness rodam automaticamente em cada escrita ↑
```

1. **/new-spec** — cria a spec (o quê/por quê + acceptance criteria).
2. **/clarify** — caça ambiguidade ANTES de planejar (gate de qualidade).
3. **humano aprova** a spec → `Approved`.
4. **/gen-plan + /gen-tasks** — como + passos testáveis.
5. **/analyze** — consistência cruzada spec↔plan↔tasks (matriz de cobertura).
6. **/implement-spec** — implementa task a task; os gates do harness impõem
   spec aprovada, trace e ausência de secrets a cada arquivo.
7. **@evaluator** — mede cada AC (PASS/FAIL) e fecha o loop evaluator-optimizer.
8. **/validate-all** — lint + type-check + testes + audits do harness.

---

## Vocabulário

### Check
A unidade do harness. Um script com exit code que afirma "isto deve ser
verdade". `gate` bloqueia tool calls; `audit` reporta sob demanda. Vive em
`.opencode/harness/checks/`. Veja a skill `harness-checks`.

### Registry
`.opencode/harness/registry.json` — declara quais checks existem, prioridade,
quando rodam e se bloqueiam. **Adicionar uma regra = adicionar um arquivo +
uma entrada aqui.** Zero mudança no plugin. É a extensibilidade do setup.

### Loop state
`.opencode/harness/state/current.json` — a fase atual do loop e a spec ativa,
mantidos pelo plugin `loop-state`. É o "ground truth" do loop, fora do contexto
volátil do LLM. Sobrevive à compactação de contexto.

### Loop evaluator-optimizer
O loop central: o `@developer` gera, o `@evaluator` julga cada acceptance
criterion como PASS/FAIL, e o desenvolvedor refina. Para quando todos passam,
ou **escala para humano** após N iterações sem convergir.

### Gate humano
Pontos onde o agente para e o humano decide (aprovar spec, aprovar plano).
O agente propõe; o humano dispõe.

---

## Harness vs prosa (por que não só documentar?)

| | Prosa (README/AGENTS.md) | Harness (check) |
|---|---|---|
| Quando atua | quando o agente lembra | sempre, antes da ação |
| Violação | silenciosa | bloqueia + explica |
| CI | precisa reimplementar | mesmo script |
| Evolução | edita texto, ninguém aplica | adiciona check, vale na hora |

Prosa explica a intenção (e continua importante — veja a constituição).
O harness garante a execução. Você precisa dos dois.

---

## Spec-Driven Development (a base)

O harness impõe um processo; o processo é o SDD. Os conceitos de spec, plan,
tasks, acceptance criteria e constituição estão detalhados nas skills
`spec-writing` e `task-breakdown` e em `docs/specs/README.md`. Em uma linha:
**a spec é a fonte da verdade; nada de código sem spec; todo código rastreia
para uma spec.**
