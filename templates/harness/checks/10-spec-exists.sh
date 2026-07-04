#!/usr/bin/env bash
# 10-spec-exists — GATE
# Regra: não se escreve código de produção sem NENHUMA spec no repo.
# É a rede de segurança mais grossa do SDD: o projeto adotou specs,
# então código sem nenhum artefato é quase sempre deslize de processo.
# shellcheck disable=SC2034,SC1091  # CHECK_ID é consumido por lib/common.sh
CHECK_ID="spec-exists"
source "$(dirname "$0")/../lib/common.sh"

f="${HARNESS_FILE:-}"
[[ -z "$f" ]] && pass
is_exempt_path "$f" && pass
is_exempt_file "$f" && pass
is_production_code "$f" || pass

if ! any_spec_exists; then
  block "código de produção sem nenhuma spec em docs/specs/." \
    "Arquivo: $f" \
    "" \
    "Antes de escrever código:" \
    "  /new-spec      cria a spec da feature" \
    "  /clarify       remove ambiguidades" \
    "  /gen-plan      → /gen-tasks" \
    "  /implement-spec então implemente" \
    "" \
    "Todo arquivo de produção rastreia para uma spec (P1 da constituição)."
fi
pass
