#!/usr/bin/env bats
# Testes do setup-opencode-harness (SDD + harness determinístico + loop)

SCRIPT_DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"

setup() {
  export WORK_DIR
  WORK_DIR="$(mktemp -d)"
  cp -a "$SCRIPT_DIR"/* "$WORK_DIR/"
  cd "$WORK_DIR"
}

teardown() {
  rm -rf "$WORK_DIR"
}

@test "setup.sh roda sem erro em modo não-interativo" {
  run bash setup.sh --answers tests/fixtures/answers.env
  echo "$output"
  [ "$status" -eq 0 ]
}

@test "agentes SDD + evaluator são instalados" {
  bash setup.sh --answers tests/fixtures/answers.env
  [ -f .opencode/agents/spec-author.md ]
  [ -f .opencode/agents/planner.md ]
  [ -f .opencode/agents/developer.md ]
  [ -f .opencode/agents/reviewer.md ]
  [ -f .opencode/agents/tester.md ]
  [ -f .opencode/agents/evaluator.md ]
}

@test "agentes têm modelo substituído (não contém {{MODEL}})" {
  bash setup.sh --answers tests/fixtures/answers.env
  run grep -r '{{MODEL}}' .opencode/agents/
  [ "$status" -ne 0 ]
}

@test "skills do núcleo SDD + harness são instaladas" {
  bash setup.sh --answers tests/fixtures/answers.env
  [ -d .opencode/skills/spec-writing ]
  [ -d .opencode/skills/task-breakdown ]
  [ -d .opencode/skills/testing ]
  [ -d .opencode/skills/git-workflow ]
  [ -d .opencode/skills/loop-engineering ]
  [ -d .opencode/skills/harness-checks ]
}

@test "skills condicionais por perfil/stack são instaladas" {
  bash setup.sh --answers tests/fixtures/answers.env
  # perfil ambos + TypeScript + Python + React + Docker + infra
  [ -d .opencode/skills/typescript-node ]
  [ -d .opencode/skills/python-fastapi ]
  [ -d .opencode/skills/react-frontend ]
  [ -d .opencode/skills/docker-dev ]
  [ -d .opencode/skills/infra-sdd ]
}

@test "skills NÃO selecionadas não são instaladas" {
  bash setup.sh --answers tests/fixtures/answers.env
  [ ! -d .opencode/skills/dotnet-api ]
  [ ! -d .opencode/skills/nextjs-fullstack ]
}

@test "commands SDD + harness são instalados" {
  bash setup.sh --answers tests/fixtures/answers.env
  [ -f .opencode/commands/new-spec.md ]
  [ -f .opencode/commands/gen-plan.md ]
  [ -f .opencode/commands/gen-tasks.md ]
  [ -f .opencode/commands/implement-spec.md ]
  [ -f .opencode/commands/spec-status.md ]
  [ -f .opencode/commands/validate-all.md ]
  [ -f .opencode/commands/clarify.md ]
  [ -f .opencode/commands/analyze.md ]
  [ -f .opencode/commands/checklist.md ]
  [ -f .opencode/commands/converge.md ]
  [ -f .opencode/commands/trace.md ]
  [ -f .opencode/commands/why.md ]
  [ -f .opencode/commands/harness-status.md ]
}

@test "docs/specs é criado com README, constitution e TEMPLATE" {
  bash setup.sh --answers tests/fixtures/answers.env
  [ -f docs/specs/README.md ]
  [ -f docs/specs/constitution.md ]
  [ -f docs/specs/TEMPLATE/spec.md ]
  [ -f docs/specs/TEMPLATE/plan.md ]
  [ -f docs/specs/TEMPLATE/tasks.md ]
}

@test "plugins harness e loop-state são instalados" {
  bash setup.sh --answers tests/fixtures/answers.env
  [ -f .opencode/plugins/harness.ts ]
  [ -f .opencode/plugins/loop-state.ts ]
}

@test "harness é instalado (registry + checks + lib + state)" {
  bash setup.sh --answers tests/fixtures/answers.env
  [ -f .opencode/harness/registry.json ]
  [ -f .opencode/harness/README.md ]
  [ -f .opencode/harness/lib/common.sh ]
  [ -f .opencode/harness/checks/10-spec-exists.sh ]
  [ -f .opencode/harness/checks/40-no-secrets.sh ]
  [ -f .opencode/harness/state/current.json ]
  run jq empty .opencode/harness/registry.json
  [ "$status" -eq 0 ]
}

@test "checks do harness são executáveis" {
  bash setup.sh --answers tests/fixtures/answers.env
  [ -x .opencode/harness/checks/10-spec-exists.sh ]
  [ -x .opencode/harness/checks/50-ac-coverage.sh ]
}

@test "check ac-coverage roda standalone sem specs (exit 0)" {
  bash setup.sh --answers tests/fixtures/answers.env
  run bash .opencode/harness/checks/50-ac-coverage.sh
  [ "$status" -eq 0 ]
}

@test "opencode.json é JSON válido" {
  bash setup.sh --answers tests/fixtures/answers.env
  run jq empty opencode.json
  [ "$status" -eq 0 ]
}

@test "opencode.json tem default_agent correto" {
  bash setup.sh --answers tests/fixtures/answers.env
  run jq -r '.default_agent' opencode.json
  [ "$output" = "spec-author" ]
}

@test "opencode.json tem MCP github e context7 habilitados" {
  bash setup.sh --answers tests/fixtures/answers.env
  run jq -r '.mcp.github.enabled' opencode.json
  [ "$output" = "true" ]
  run jq -r '.mcp.context7.enabled' opencode.json
  [ "$output" = "true" ]
}

@test "opencode.json tem MCP aws (perfil infra com AWS)" {
  bash setup.sh --answers tests/fixtures/answers.env
  run jq -r '.mcp.aws.enabled' opencode.json
  [ "$output" = "true" ]
}

@test "opencode.json tem MCP kubernetes opt-in (enabled false)" {
  bash setup.sh --answers tests/fixtures/answers.env
  run jq -r '.mcp.kubernetes.enabled' opencode.json
  [ "$output" = "false" ]
}

@test "AGENTS.md é gerado com o fluxo SDD + harness" {
  bash setup.sh --answers tests/fixtures/answers.env
  [ -f AGENTS.md ]
  run grep -c '@spec-author' AGENTS.md
  [ "$output" -ge 1 ]
  run grep -c 'Harness' AGENTS.md
  [ "$output" -ge 1 ]
}

@test "references/ é criado" {
  bash setup.sh --answers tests/fixtures/answers.env
  [ -f .opencode/references/README.md ]
  [ -d .opencode/references/specs ]
}

@test "--help mostra usage e sai com 0" {
  run bash setup.sh --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"OpenCode Harness Setup"* ]]
}
