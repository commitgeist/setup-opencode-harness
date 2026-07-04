#!/usr/bin/env bash
# 30-trace-comment — GATE
# Regra: todo arquivo de produção NOVO carrega um comentário de rastreio
# "Spec: docs/specs/NNNN-..." no topo. É o que torna a rastreabilidade
# verificável por máquina (não confiança no agente).
# shellcheck disable=SC2034,SC1091  # CHECK_ID é consumido por lib/common.sh
CHECK_ID="trace-comment"
source "$(dirname "$0")/../lib/common.sh"

f="${HARNESS_FILE:-}"
content="${HARNESS_CONTENT:-}"
[[ -z "$f" ]] && pass
is_exempt_path "$f" && pass
is_exempt_file "$f" && pass
is_test_file "$f" && pass
is_production_code "$f" || pass

# Só checa quando temos o conteúdo a ser escrito (creates)
[[ -z "$content" || ! -f "$content" ]] && pass

# Procura "Spec: docs/specs/NNNN" nas primeiras 15 linhas
if ! head -15 "$content" | grep -qiE 'spec:[[:space:]]*docs/specs/[0-9]{4}-'; then
  block "arquivo de produção sem comentário de rastreio." \
    "Arquivo: $f" \
    "" \
    "Adicione no topo do arquivo (ajuste o comentário à linguagem):" \
    "  // Spec: docs/specs/NNNN-slug" \
    "  # Spec: docs/specs/NNNN-slug" \
    "" \
    "Isso liga cada linha de código à spec que a justifica."
fi
pass
