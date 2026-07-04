#!/usr/bin/env bash
# 40-no-secrets — GATE (segurança)
# Regra: nunca escrever secret hardcoded em arquivo versionado.
# OWASP A02/A07 — secrets em código é uma das falhas mais comuns e caras.
# shellcheck disable=SC2034,SC1091  # CHECK_ID é consumido por lib/common.sh
CHECK_ID="no-secrets"
source "$(dirname "$0")/../lib/common.sh"

f="${HARNESS_FILE:-}"
content="${HARNESS_CONTENT:-}"
[[ -z "$f" ]] && pass
[[ -z "$content" || ! -f "$content" ]] && pass

# Padrões de secret de alta confiança (baixo falso-positivo)
hits=""
grep -nE 'AKIA[0-9A-Z]{16}' "$content" >/dev/null 2>&1 && hits+="AWS Access Key ID; "
grep -nE '-----BEGIN ([A-Z]+ )?PRIVATE KEY-----' "$content" >/dev/null 2>&1 && hits+="chave privada PEM; "
grep -niE '(password|passwd|secret|api[_-]?key|token)[[:space:]]*[:=][[:space:]]*["'"'"'][A-Za-z0-9+/_-]{12,}' "$content" >/dev/null 2>&1 && hits+="credencial literal; "
grep -nE 'xox[baprs]-[0-9A-Za-z-]{10,}' "$content" >/dev/null 2>&1 && hits+="token Slack; "
grep -nE 'gh[pousr]_[0-9A-Za-z]{30,}' "$content" >/dev/null 2>&1 && hits+="token GitHub; "

if [[ -n "$hits" ]]; then
  block "possível secret hardcoded detectado: ${hits%; }" \
    "Arquivo: $f" \
    "" \
    "Secrets nunca vão no código. Use variável de ambiente / Key Vault /" \
    "Secrets Manager. Se for falso-positivo, ajuste o padrão ou desative" \
    "este check no harness/registry.json."
fi
pass
