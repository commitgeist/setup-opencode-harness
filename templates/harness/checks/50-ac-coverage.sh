#!/usr/bin/env bash
# 50-ac-coverage — AUDIT (rodado por /analyze e /validate-all, não bloqueia tool)
# Regra: todo acceptance criterion (AC-N) declarado em spec.md aparece
# referenciado em tasks.md. AC órfão = requisito que ninguém vai implementar.
#
# Uso: 50-ac-coverage.sh [NNNN]   (sem arg = todas as specs)
# shellcheck disable=SC2034,SC1091  # CHECK_ID é consumido por lib/common.sh
CHECK_ID="ac-coverage"
source "$(dirname "$0")/../lib/common.sh"

target="${1:-}"
fail=0

check_one() {
  local dir="$1" name
  name="$(basename "$dir")"
  [[ -f "$dir/spec.md" ]] || return 0

  local acs
  acs="$(grep -oE 'AC-[0-9]+' "$dir/spec.md" | sort -u)"
  [[ -z "$acs" ]] && { echo "  [$name] nenhum AC-N declarado em spec.md"; return 0; }

  local tasks_file="$dir/tasks.md" ac missing=""
  for ac in $acs; do
    if [[ ! -f "$tasks_file" ]] || ! grep -q "$ac" "$tasks_file"; then
      missing+="$ac "
    fi
  done

  if [[ -n "$missing" ]]; then
    echo "  ❌ [$name] AC sem task: ${missing}"
    fail=1
  else
    echo "  ✅ [$name] todos os AC têm task"
  fi
}

echo "── Cobertura de Acceptance Criteria (spec → tasks) ──"
if [[ -n "$target" ]]; then
  d="$(spec_dir_for "$target")"
  [[ -z "$d" ]] && { echo "spec $target não encontrada"; exit 2; }
  check_one "$d"
else
  while IFS= read -r d; do [[ -n "$d" ]] && check_one "$d"; done <<< "$(all_spec_dirs)"
fi

exit "$fail"
