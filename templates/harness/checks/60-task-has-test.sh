#!/usr/bin/env bash
# 60-task-has-test — AUDIT (rodado por /analyze e /validate-all, não bloqueia tool)
# Regra: toda task em tasks.md referencia um teste. Task sem teste vira
# código sem verificação (viola P2 da constituição).
#
# Uso: 60-task-has-test.sh [NNNN]   (sem arg = todas as specs)
# shellcheck disable=SC2034,SC1091  # CHECK_ID é consumido por lib/common.sh
CHECK_ID="task-has-test"
source "$(dirname "$0")/../lib/common.sh"

target="${1:-}"
fail=0

check_one() {
  local dir="$1" name
  name="$(basename "$dir")"
  local tasks_file="$dir/tasks.md"
  [[ -f "$tasks_file" ]] || return 0

  # Conta tasks (linhas de checkbox) e quantas mencionam teste
  local total tested
  total="$(grep -cE '^\s*-\s*\[[ xX]\]' "$tasks_file" || true)"
  tested="$(grep -E '^\s*-\s*\[[ xX]\]' "$tasks_file" | grep -ciE 'test|teste' || true)"

  [[ "$total" -eq 0 ]] && { echo "  [$name] nenhuma task declarada"; return 0; }

  if [[ "$tested" -lt "$total" ]]; then
    echo "  ⚠️  [$name] $tested/$total tasks mencionam teste"
    fail=1
  else
    echo "  ✅ [$name] $total/$total tasks com teste"
  fi
}

echo "── Tasks com teste associado ──"
if [[ -n "$target" ]]; then
  d="$(spec_dir_for "$target")"
  [[ -z "$d" ]] && { echo "spec $target não encontrada"; exit 2; }
  check_one "$d"
else
  while IFS= read -r d; do [[ -n "$d" ]] && check_one "$d"; done <<< "$(all_spec_dirs)"
fi

exit "$fail"
