# Harness — checks determinísticos

> O harness é a diferença entre "o agente *deveria* seguir o processo" e
> "o processo é **imposto por máquina**". Cada regra do projeto que pode ser
> verificada vira um **check**: um script com exit code. O plugin
> `harness.ts` roda os checks relevantes **antes** de cada tool call e
> **bloqueia** o que falha.

## Por que (escalabilidade + versatilidade)

Regras de processo viram dívida quando vivem só em prosa (README, AGENTS.md):
o agente "esquece", o humano não percebe, e a regra é violada silenciosamente.
O harness transforma cada regra em **verificação executável** — a mesma fonte
de verdade usada pelo agente (gate), pelo `/validate-all` e pela CI.

**Cresce conforme o uso:** adicionar uma regra = adicionar um arquivo
`checks/NN-nome.sh` + uma entrada em `registry.json`. **Zero** mudança no
plugin ou no core. Remover = `"enabled": false`. É o modelo do GitHub Spec Kit
(extensions/presets) aplicado a gates.

## Anatomia

```
harness/
  registry.json        ← declara cada check (prioridade, quando roda, bloqueia?)
  lib/common.sh        ← helpers compartilhados (classificar arquivo, ler status de spec)
  checks/
    10-spec-exists.sh    GATE  — código sem nenhuma spec
    20-spec-approved.sh  GATE  — spec/plano ativos não aprovados
    30-trace-comment.sh  GATE  — código novo sem "Spec: docs/specs/NNNN"
    40-no-secrets.sh     GATE  — secret hardcoded
    50-ac-coverage.sh    AUDIT — AC sem task (rodado por /analyze)
    60-task-has-test.sh  AUDIT — task sem teste (rodado por /analyze)
  state/current.json   ← fase atual do loop + spec ativa (mantido pelos plugins)
```

## Modos de check

| Modo | Quando roda | Efeito |
|---|---|---|
| `gate` | `tool.execute.before` (toda vez que a tool em `on` é chamada) | Exit ≠ 0 **bloqueia** a tool |
| `audit` | Sob demanda (`/analyze`, `/validate-all`, CI) | Exit ≠ 0 **reporta**, não bloqueia |

## Contrato de um check

Recebe contexto por variáveis de ambiente (exportadas pelo plugin):

| Var | Significado |
|---|---|
| `HARNESS_TOOL` | nome da tool (`write`, `edit`, `bash`, ...) |
| `HARNESS_FILE` | caminho do arquivo alvo |
| `HARNESS_COMMAND` | comando bash (quando a tool é `bash`) |
| `HARNESS_CONTENT` | arquivo temp com o conteúdo a escrever |
| `HARNESS_PHASE` | fase do loop (`spec`/`plan`/`implement`/...) |
| `HARNESS_SPEC` | número da spec ativa (`NNNN`) |
| `HARNESS_ROOT` | raiz do projeto |

Saída:

- `exit 0` → **passou** (libera a tool)
- `exit ≠ 0` → **bloqueia**; o stdout do script é a mensagem mostrada

## Como adicionar um check (exemplo)

1. Crie `checks/70-no-todo.sh`:
   ```bash
   #!/usr/bin/env bash
   CHECK_ID="no-todo"
   source "$(dirname "$0")/../lib/common.sh"
   [[ -f "${HARNESS_CONTENT:-/dev/null}" ]] || pass
   grep -qiE 'TODO|FIXME' "$HARNESS_CONTENT" \
     && block "código novo contém TODO/FIXME — resolva ou abra uma task."
   pass
   ```
2. Registre em `registry.json`:
   ```json
   { "id": "no-todo", "script": "70-no-todo.sh", "enabled": true,
     "priority": 70, "mode": "gate", "on": ["write","create"], "blocking": true,
     "description": "Bloqueia TODO/FIXME em código novo." }
   ```
3. Pronto. Sem reiniciar nada além da sessão do OpenCode.

## Como desligar / afrouxar

- Desligar um check: `"enabled": false` no registry.
- Transformar gate em aviso: mude `"mode"` para `"audit"` (continua rodando em
  `/validate-all`, mas para de bloquear tool calls).
- Ajustar escopo: edite o `on` (ex.: rodar só em `write`, não em `edit`).
