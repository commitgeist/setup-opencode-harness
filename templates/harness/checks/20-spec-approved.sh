#!/usr/bin/env bash
# 20-spec-approved — GATE
# Regra: quando há uma spec ATIVA (state do loop) e o agente está na fase
# de implementação, essa spec e seu plano devem estar Approved.
# Sem isso, escrever código pula os gates humanos (P3 da constituição).
# shellcheck disable=SC2034,SC1091  # CHECK_ID é consumido por lib/common.sh
CHECK_ID="spec-approved"
source "$(dirname "$0")/../lib/common.sh"

f="${HARNESS_FILE:-}"
[[ -z "$f" ]] && pass
is_exempt_path "$f" && pass
is_exempt_file "$f" && pass
is_production_code "$f" || pass

# Só age quando o loop declara uma spec ativa
spec_num="${HARNESS_SPEC:-}"
[[ -z "$spec_num" ]] && pass

dir="$(spec_dir_for "$spec_num")"
[[ -z "$dir" ]] && pass

spec_status="$(artifact_status "$dir/spec.md")"
plan_status="$(artifact_status "$dir/plan.md")"

if [[ "$spec_status" != "approved" && "$spec_status" != "implemented" ]]; then
  block "spec $spec_num não está aprovada (status: $spec_status)." \
    "Arquivo: $f" \
    "Um humano precisa marcar spec.md como 'Approved' antes de implementar."
fi

if [[ "$plan_status" != "approved" && "$plan_status" != "implemented" ]]; then
  block "plano da spec $spec_num não está aprovado (status: $plan_status)." \
    "Arquivo: $f" \
    "Rode /gen-plan, revise e marque plan.md como 'Approved'."
fi
pass
