---
name: harness-checks
description: >
  Como escrever, registrar e operar checks do harness — as regras
  executáveis que o plugin impõe antes de cada tool call. Invocar ao
  adicionar uma nova regra de processo/qualidade ou ajustar um gate.
---

# Harness — escrever checks

Uma regra que vive só em prosa é uma regra que será violada. O harness
transforma cada regra verificável num **check**: um script com exit code,
imposto por máquina antes da tool call.

## Anatomia

```
.opencode/harness/
  registry.json     ← declara os checks (prioridade, quando rodam, bloqueiam?)
  lib/common.sh     ← helpers (classificar arquivo, ler status de spec)
  checks/NN-nome.sh ← a regra, como script
  state/current.json← fase do loop + spec ativa
```

## Contrato de um check

Recebe contexto por env (exportado pelo plugin `harness`):

| Var | Significado |
|---|---|
| `HARNESS_TOOL` | tool chamada (`write`/`edit`/`bash`/...) |
| `HARNESS_FILE` | arquivo alvo |
| `HARNESS_COMMAND` | comando bash (quando a tool é `bash`) |
| `HARNESS_CONTENT` | arquivo temp com o conteúdo a escrever |
| `HARNESS_PHASE` / `HARNESS_SPEC` | fase do loop / spec ativa |
| `HARNESS_ROOT` | raiz do projeto |

Saída: `exit 0` passa; `exit ≠ 0` bloqueia e o stdout vira a mensagem.

## Modos

- `gate` — roda em `tool.execute.before`; bloqueia a tool. Para regras que
  NÃO podem ser violadas (sem spec, secret hardcoded, sem trace).
- `audit` — roda sob demanda (`/analyze`, `/validate-all`, CI); reporta.
  Para regras de cobertura/consistência que orientam, mas não travam o fluxo.

## Receita: novo check em 3 passos

1. Escreva `checks/70-no-todo.sh`:
   ```bash
   #!/usr/bin/env bash
   CHECK_ID="no-todo"
   source "$(dirname "$0")/../lib/common.sh"
   [[ -f "${HARNESS_CONTENT:-/dev/null}" ]] || pass
   grep -qiE 'TODO|FIXME' "$HARNESS_CONTENT" \
     && block "código novo com TODO/FIXME — resolva ou abra uma task."
   pass
   ```
2. Registre em `registry.json`:
   ```json
   { "id":"no-todo","script":"70-no-todo.sh","enabled":true,"priority":70,
     "mode":"gate","on":["write","create"],"blocking":true,
     "description":"Bloqueia TODO/FIXME em código novo." }
   ```
3. Reinicie a sessão do OpenCode. Pronto — sem tocar no plugin.

## Princípios para checks bons

- **Determinístico**: mesma entrada, mesma saída. Sem rede, sem flaky.
- **Rápido**: roda a cada tool call; milissegundos, não segundos.
- **Baixo falso-positivo**: um gate que grita à toa será desligado por todos.
  Na dúvida, comece como `audit` e promova a `gate` quando confiar.
- **Mensagem acionável**: diga O QUE falta e QUAL command resolve.
- **Escopo claro**: use os helpers de `common.sh` para isentar docs/testes/config.

## Operação

- Desligar: `"enabled": false`.
- Afrouxar: `gate` → `audit`.
- Depurar um check isolado:
  ```bash
  HARNESS_FILE=src/x.ts HARNESS_CONTENT=/tmp/c \
    bash .opencode/harness/checks/30-trace-comment.sh; echo "exit=$?"
  ```
- A MESMA lista de checks roda no agente, no `/validate-all` e na CI —
  é o que garante que o que o agente respeita é o que o pipeline cobra.
