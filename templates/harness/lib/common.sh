#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
# harness/lib/common.sh — helpers compartilhados pelos checks
#
# Todo check em harness/checks/*.sh dá `source` neste arquivo.
# Os checks recebem contexto via variáveis de ambiente, exportadas
# pelo plugin harness.ts antes de rodar o script:
#
#   HARNESS_TOOL      nome da tool (write|edit|bash|...)
#   HARNESS_FILE      caminho do arquivo alvo (quando aplicável)
#   HARNESS_COMMAND   comando bash (quando a tool é bash)
#   HARNESS_CONTENT   caminho de um arquivo temp com o conteúdo a escrever
#   HARNESS_PHASE     fase atual do loop (spec|plan|tasks|implement|review|idle)
#   HARNESS_SPEC      número da spec ativa (NNNN), quando o loop declara uma
#   HARNESS_ROOT      raiz do projeto
#
# Contrato de saída de um check:
#   exit 0   → PASSOU (libera a tool)
#   exit !=0 → BLOQUEIA. Escreva no stdout a mensagem que o humano/agente vê.
#
# Princípio: um check é uma regra EXECUTÁVEL, não um parágrafo de prosa.
# Se você consegue escrever a regra como "isto deve ser verdade", consegue
# escrever um check.
# ─────────────────────────────────────────────────────────────
set -euo pipefail

HARNESS_ROOT="${HARNESS_ROOT:-$(pwd)}"
SPECS_DIR="${HARNESS_ROOT}/docs/specs"

# ── classificação de arquivos ──────────────────────────────

# Extensões consideradas "código de produção"
is_production_code() {
  local f="$1"
  [[ "$f" =~ \.(ts|tsx|js|jsx|py|cs|go|rs|java|tf|sql)$ ]]
}

# Paths sempre isentos de gate (docs, testes, config, build)
is_exempt_path() {
  local f="$1"
  [[ "$f" =~ /(node_modules|\.next|dist|build|coverage|__pycache__|\.opencode|docs|tests?|__tests__|spec|fixtures|mocks|\.git|\.terraform)/ ]]
}

# Nomes de arquivo sempre isentos
is_exempt_file() {
  local f
  f="$(basename "$1")"
  [[ "$f" =~ ^(README|CHANGELOG|LICENSE|\.gitignore|\.gitkeep|package\.json|tsconfig|jest\.config|vitest\.config|\.eslint|\.prettier) ]] && return 0
  [[ "$f" =~ \.(test|spec)\. ]] && return 0
  return 1
}

# É um arquivo de teste?
is_test_file() {
  local f="$1"
  [[ "$f" =~ \.(test|spec)\. ]] && return 0
  [[ "$f" =~ /(tests?|__tests__|spec)/ ]] && return 0
  [[ "$f" =~ /test_[^/]+\.py$ ]] && return 0
  return 1
}

# ── helpers de spec ─────────────────────────────────────────

# Existe ao menos uma spec real (pasta NNNN-...) fora do TEMPLATE?
any_spec_exists() {
  [[ -d "$SPECS_DIR" ]] || return 1
  find "$SPECS_DIR" -maxdepth 1 -type d -name '[0-9][0-9][0-9][0-9]-*' 2>/dev/null | grep -q . && return 0
  return 1
}

# Lê o campo Status de um spec.md/plan.md (linha "Status: X" ou "**Status:** X")
artifact_status() {
  local file="$1"
  [[ -f "$file" ]] || { echo "Missing"; return; }
  grep -ioE '^[*_ ]*status[*_ ]*:[*_ ]*[A-Za-z]+' "$file" \
    | head -1 \
    | sed -E 's/.*:[*_ ]*//' \
    | tr '[:upper:]' '[:lower:]' \
    | xargs || echo "unknown"
}

# Caminho da pasta da spec dado o número NNNN (primeiro match)
spec_dir_for() {
  local num="$1"
  find "$SPECS_DIR" -maxdepth 1 -type d -name "${num}-*" 2>/dev/null | head -1
}

# Todas as pastas de spec reais
all_spec_dirs() {
  find "$SPECS_DIR" -maxdepth 1 -type d -name '[0-9][0-9][0-9][0-9]-*' 2>/dev/null | sort
}

# ── saída padronizada ───────────────────────────────────────

# Bloqueia com mensagem formatada e sai != 0
block() {
  echo "⛔ HARNESS [$CHECK_ID]: $1"
  shift || true
  local line
  for line in "$@"; do echo "   $line"; done
  exit 1
}

# Passa silenciosamente
pass() { exit 0; }
