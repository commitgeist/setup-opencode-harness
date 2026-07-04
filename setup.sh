#!/usr/bin/env bash
# shellcheck disable=SC2016  # single quotes intencionais ($schema e backticks literais)
set -euo pipefail

# ═════════════════════════════════════════════════════════
# OpenCode Harness Setup v1 — SDD + harness determinístico + loop engineering
#
# Uso:
#   ./setup.sh                      # interativo
#   ./setup.sh --answers ans.env    # não-interativo (CI / padronização de time)
#   ./setup.sh --help
#
# Filosofia: o Spec-Driven Development define o processo; o HARNESS o impõe.
# Cada regra verificável vira um check (script com exit code) que o plugin
# roda ANTES de cada ação do agente e bloqueia se falhar. A mesma lista de
# checks roda no agente, no /validate-all e na CI.
#
#   spec → clarify → plan → tasks → analyze → implement → evaluate(loop) → PR
#   └──────── gates do harness rodam automaticamente em cada escrita ────────┘
#
# Cresce conforme o uso: adicionar um check = um arquivo em harness/checks/
# + uma entrada no registry.json. Zero mudança no core.
#
# Arquitetura: os arquivos vivem em templates/ (versionados, diffáveis).
# Este script só pergunta, copia, substitui placeholders e valida.
# O único arquivo montado dinamicamente é o opencode.json — via jq,
# garantindo JSON válido sempre.
# ═════════════════════════════════════════════════════════

VERSION="1.0.0"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TPL_DIR="$SCRIPT_DIR/templates"

# ── cores (desligam se stdout não é terminal) ──
if [[ -t 1 ]]; then
  RED=$'\033[0;31m'; GREEN=$'\033[0;32m'; CYAN=$'\033[0;36m'; YELLOW=$'\033[1;33m'; NC=$'\033[0m'
else
  RED=""; GREEN=""; CYAN=""; YELLOW=""; NC=""
fi

info() { echo "${CYAN}[setup]${NC} $*"; }
ok()   { echo "${GREEN}[ok]${NC}   $*"; }
warn() { echo "${YELLOW}[warn]${NC} $*" >&2; }
err()  { echo "${RED}[err]${NC}  $*" >&2; }

usage() {
  cat <<'EOF'
OpenCode Harness Setup v1 — SDD + harness determinístico + loop engineering

Uso:
  ./setup.sh                     Modo interativo (wizard)
  ./setup.sh --answers FILE      Modo não-interativo: lê respostas de FILE
  ./setup.sh --help              Esta ajuda

Variáveis aceitas no arquivo de respostas (ver answers.env.example):
  SCOPE, PROFILE, LANGUAGES, FRAMEWORK_BACKEND, FRONTEND, DATABASE, ORM,
  CLOUDS, IAC, CONTAINER_ORCH, USE_DOCKER, VCS, AGENTS,
  MODEL_TIER, MODEL_PLANNER, MODEL_EXECUTOR, MODEL_REVIEWER
EOF
}

# ── guarda de versão do bash (namerefs exigem 4.3+) ──
if (( BASH_VERSINFO[0] < 4 || (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] < 3) )); then
  err "bash >= 4.3 necessário (este é ${BASH_VERSION}). No macOS: brew install bash"
  exit 1
fi

# ── parse de argumentos ──
NON_INTERACTIVE=0
ANSWERS_FILE=""
while (( $# )); do
  case "$1" in
    --answers) ANSWERS_FILE="${2:?--answers exige um arquivo}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) err "Flag desconhecida: $1"; usage; exit 1 ;;
  esac
done

if [[ -n "$ANSWERS_FILE" ]]; then
  [[ -f "$ANSWERS_FILE" ]] || { err "Arquivo de respostas não encontrado: $ANSWERS_FILE"; exit 1; }
  # shellcheck source=/dev/null
  source "$ANSWERS_FILE"
  NON_INTERACTIVE=1
  info "Modo não-interativo: $ANSWERS_FILE"
fi

# ── dependências duras ──
require_cmd() {
  command -v "$1" >/dev/null 2>&1 || { err "Dependência ausente: $1 — $2"; exit 1; }
}
require_cmd jq "instale: apt install jq | brew install jq"
[[ -d "$TPL_DIR" ]] || { err "templates/ não encontrado ao lado do script"; exit 1; }

# ═════════════════════════════════════════════════════════
# Helpers de pergunta
# ═════════════════════════════════════════════════════════

ask() {
  local var="$1" prompt="$2" default="$3" current answer
  current="${!var:-}"
  if (( NON_INTERACTIVE )); then
    echo "${current:-$default}"
    return
  fi
  read -r -p "${CYAN}?${NC} ${prompt} [${default}]: " answer
  echo "${answer:-$default}"
}

pick() {
  local var="$1" prompt="$2" options="$3" current
  current="${!var:-}"
  if (( NON_INTERACTIVE )); then
    echo "${current:-${options%%,*}}"
    return
  fi
  local opts=() opt
  IFS=',' read -ra opts <<< "$options"
  echo "${CYAN}?${NC} ${prompt}" >&2
  select opt in "${opts[@]}"; do
    [[ -n "${opt:-}" ]] && { echo "$opt"; break; }
  done
}

multiselect() {
  local var="$1" prompt="$2" options="$3"
  local -n __ms_out="$4"
  local current="${!var:-}"
  __ms_out=()
  if (( NON_INTERACTIVE )); then
    if [[ -n "$current" ]]; then
      local piece
      IFS=',' read -ra __ms_out <<< "$current"
      local i=0
      for piece in "${__ms_out[@]}"; do
        __ms_out[i]="$(echo "$piece" | xargs)"; ((i++)) || true
      done
    fi
    return
  fi
  local opts=() raw picks=() p i
  IFS=',' read -ra opts <<< "$options"
  echo "${CYAN}?${NC} ${prompt}" >&2
  echo "  (números separados por vírgula, ex: 1,3 — Enter vazio = nenhum)" >&2
  for i in "${!opts[@]}"; do echo "  $((i+1))) ${opts[$i]}" >&2; done
  read -r -p "Escolha: " raw
  [[ -z "$raw" ]] && return
  IFS=',' read -ra picks <<< "$raw"
  for p in "${picks[@]}"; do
    p="${p// /}"
    if [[ "$p" =~ ^[0-9]+$ ]] && (( p >= 1 && p <= ${#opts[@]} )); then
      __ms_out+=("${opts[$((p-1))]}")
    fi
  done
}

has() {
  local needle="$1"; shift
  local x
  for x in "$@"; do [[ "$x" == "$needle" ]] && return 0; done
  return 1
}

backup_if_exists() {
  local target="$1"
  if [[ -e "$target" ]]; then
    local bak
    bak="${target}.bak.$(date +%Y%m%d%H%M%S)"
    cp -a "$target" "$bak"
    warn "Existente preservado: $bak"
  fi
}

# ═════════════════════════════════════════════════════════
# 1. ESCOPO
# ═════════════════════════════════════════════════════════
echo ""
echo "${CYAN}╔════════════════════════════════════════════╗${NC}"
echo "${CYAN}║   OpenCode Harness Setup Wizard v${VERSION}      ║${NC}"
echo "${CYAN}╚════════════════════════════════════════════╝${NC}"
echo ""

SCOPE="$(pick SCOPE "Instalação local (repo atual) ou global (~/.config/opencode)?" "local,global")"

if [[ "$SCOPE" == "global" ]]; then
  TARGET="$HOME/.config/opencode"
  CONFIG_FILE="$TARGET/opencode.json"
  AGENTS_MD="$TARGET/AGENTS.md"
  AGENTS_DIR="$TARGET/agents"
  SKILLS_DIR="$TARGET/skills"
  COMMANDS_DIR="$TARGET/commands"
  SPECS_DIR=""
else
  TARGET="$(pwd)"
  CONFIG_FILE="$TARGET/opencode.json"
  AGENTS_MD="$TARGET/AGENTS.md"
  AGENTS_DIR="$TARGET/.opencode/agents"
  SKILLS_DIR="$TARGET/.opencode/skills"
  COMMANDS_DIR="$TARGET/.opencode/commands"
  SPECS_DIR="$TARGET/docs/specs"
fi
mkdir -p "$AGENTS_DIR" "$SKILLS_DIR" "$COMMANDS_DIR"
[[ -n "$SPECS_DIR" ]] && mkdir -p "$SPECS_DIR"
info "Destino: $TARGET"

# ═════════════════════════════════════════════════════════
# 2. PERFIL + STACK
# ═════════════════════════════════════════════════════════
echo ""; echo "${YELLOW}--- Perfil de trabalho ---${NC}"
echo "  Isso adapta as skills, a linguagem das specs e os MCPs ao seu dia a dia." >&2
PROFILE="$(pick PROFILE "Qual seu perfil?" "dev,infra,ambos")"

# Inicializa arrays (podem não ser perguntados conforme o perfil)
languages=(); dbs=(); clouds=()
# Defaults que RESPEITAM valores vindos do answers.env (não sobrescrevem)
FRAMEWORK_BACKEND="${FRAMEWORK_BACKEND:-Nenhum}"
FRONTEND="${FRONTEND:-Nenhum}"
ORM="${ORM:-Nenhum}"
IAC="${IAC:-Nenhum}"
CONTAINER_ORCH="${CONTAINER_ORCH:-Nenhum}"

# --- Stack de desenvolvimento (perfil dev ou ambos) ---
if [[ "$PROFILE" != "infra" ]]; then
  echo ""; echo "${YELLOW}--- Linguagem(ns) de backend ---${NC}"
  multiselect LANGUAGES "Quais linguagens de backend?" "TypeScript/Node.js,Python,C#/.NET,Go,Rust,Java" languages

  echo ""; echo "${YELLOW}--- Framework backend ---${NC}"
  if has "TypeScript/Node.js" "${languages[@]:-}"; then
    FRAMEWORK_BACKEND="$(pick FRAMEWORK_BACKEND "Framework Node.js?" "Express,Fastify,NestJS,Hono,Nenhum")"
  elif has "Python" "${languages[@]:-}"; then
    FRAMEWORK_BACKEND="$(pick FRAMEWORK_BACKEND "Framework Python?" "FastAPI,Django,Flask,Nenhum")"
  elif has "C#/.NET" "${languages[@]:-}"; then
    FRAMEWORK_BACKEND="$(pick FRAMEWORK_BACKEND "Framework .NET?" "Minimal API,ASP.NET MVC,Nenhum")"
  elif has "Go" "${languages[@]:-}"; then
    FRAMEWORK_BACKEND="$(pick FRAMEWORK_BACKEND "Framework Go?" "Gin,Echo,Chi,stdlib,Nenhum")"
  fi

  echo ""; echo "${YELLOW}--- Frontend ---${NC}"
  FRONTEND="$(pick FRONTEND "Usa frontend?" "React,Next.js,Vue,Angular,Svelte,Nenhum")"

  echo ""; echo "${YELLOW}--- Banco de dados ---${NC}"
  multiselect DATABASE "Quais bancos?" "PostgreSQL,MySQL,MongoDB,Redis,SQLite,Nenhum" dbs

  echo ""; echo "${YELLOW}--- ORM / Query builder ---${NC}"
  if has "TypeScript/Node.js" "${languages[@]:-}"; then
    ORM="$(pick ORM "ORM?" "Prisma,Drizzle,TypeORM,Nenhum")"
  elif has "Python" "${languages[@]:-}"; then
    ORM="$(pick ORM "ORM?" "SQLAlchemy,Django ORM,Tortoise,Nenhum")"
  elif has "C#/.NET" "${languages[@]:-}"; then
    ORM="$(pick ORM "ORM?" "Entity Framework,Dapper,Nenhum")"
  fi
fi

# --- Stack de infra (perfil infra ou ambos) ---
if [[ "$PROFILE" != "dev" ]]; then
  echo ""; echo "${YELLOW}--- Clouds ---${NC}"
  multiselect CLOUDS "Quais clouds?" "AWS,Azure,GCP,Nenhum" clouds

  echo ""; echo "${YELLOW}--- IaC ---${NC}"
  IAC="$(pick IAC "Ferramenta de IaC?" "Terraform,CloudFormation,Bicep,Pulumi,Nenhum")"

  echo ""; echo "${YELLOW}--- Orquestração de containers ---${NC}"
  CONTAINER_ORCH="$(pick CONTAINER_ORCH "Orquestração?" "Kubernetes,ECS,Kubernetes+ECS,Nenhum")"
fi

echo ""; echo "${YELLOW}--- Docker ---${NC}"
USE_DOCKER="$(pick USE_DOCKER "Usa Docker?" "Sim,Não")"

echo ""; echo "${YELLOW}--- Versionamento ---${NC}"
VCS="$(pick VCS "Plataforma Git?" "GitHub,GitLab,Azure DevOps,Bitbucket,Nenhum")"

# ═════════════════════════════════════════════════════════
# 3. MODELOS
# ═════════════════════════════════════════════════════════
echo ""; echo "${YELLOW}--- Modelos ---${NC}"

if (( ! NON_INTERACTIVE )); then
  echo "" >&2
  echo "${CYAN}╭─ Dica: como descobrir IDs de modelos ─────────────────────────────╮${NC}" >&2
  echo "${CYAN}│${NC}  Os IDs pré-configurados podem estar desatualizados.              ${CYAN}│${NC}" >&2
  echo "${CYAN}│${NC}  Para listar os IDs reais do seu provider, rode em outro terminal:${CYAN}│${NC}" >&2
  echo "${CYAN}│${NC}                                                                   ${CYAN}│${NC}" >&2
  echo "${CYAN}│${NC}    ${GREEN}opencode models${NC}                 # todos os providers         ${CYAN}│${NC}" >&2
  echo "${CYAN}│${NC}    ${GREEN}opencode models opencode${NC}         # só Zen (free)              ${CYAN}│${NC}" >&2
  echo "${CYAN}│${NC}    ${GREEN}opencode models openrouter${NC}       # OpenRouter                 ${CYAN}│${NC}" >&2
  echo "${CYAN}│${NC}                                                                   ${CYAN}│${NC}" >&2
  echo "${CYAN}│${NC}  Modelos free no Zen geralmente terminam com ${YELLOW}-free${NC} no ID.       ${CYAN}│${NC}" >&2
  echo "${CYAN}╰───────────────────────────────────────────────────────────────────╯${NC}" >&2
  echo "" >&2
fi

MODEL_TIER="$(pick MODEL_TIER "Como você acessa modelos?" "free-zen,multi-provider,free-openrouter,free-ollama,anthropic,openai,custom")"

model_note=""
case "$MODEL_TIER" in
  free-zen)
    def_planner="opencode/nemotron-3-ultra-free"
    def_executor="opencode/deepseek-v4-flash-free"
    def_reviewer="groq/llama-3.1-8b-instant"
    model_note="Zen free turbinado: Nemotron-3 Ultra (spec-author+planner) + DeepSeek V4 Flash (developer), ambos free no Zen. REVIEWER usa Groq llama-3.1-8b-instant (ultrarrápido e free, mas exige uma API key gratuita do Groq). Rode /models no TUI para confirmar os IDs. Modelos free podem usar seus dados para treino — não use com código sensível. Veja MODELS.md."
    ;;
  multi-provider)
    def_planner="github-models/openai/o3"
    def_executor="nvidia/qwen/qwen3-coder-480b-a35b-instruct"
    def_reviewer="groq/llama-3.1-8b-instant"
    model_note="Multi-provider (mais força, ainda free): o3 (GitHub Models) para planejamento, Qwen3 Coder 480B (Nvidia) para execução, Groq llama-3.1-8b-instant para review. Exige conta/credencial gratuita de cada provider. Veja MODELS.md."
    ;;
  free-openrouter)
    def_planner="openrouter/deepseek/deepseek-r1:free"
    def_executor="openrouter/qwen/qwen3-coder:free"
    def_reviewer="openrouter/meta-llama/llama-3.3-70b-instruct:free"
    model_note="OpenRouter free: confirme os IDs em openrouter.ai/collections/free-models (mudam com frequência). Modelos :free podem usar seus dados para treino — não use com código sensível."
    ;;
  free-ollama)
    def_planner="ollama/qwen2.5-coder:32b"
    def_executor="ollama/qwen2.5-coder:14b"
    def_reviewer="ollama/llama3.1:8b"
    model_note="Ollama local: 100% privado. Garanta que os modelos foram baixados com 'ollama pull <modelo>'. Hardware fraco = use variantes menores."
    ;;
  anthropic)
    def_planner="anthropic/claude-opus-4-5"
    def_executor="anthropic/claude-sonnet-4-6"
    def_reviewer="anthropic/claude-haiku-4-5"
    ;;
  openai)
    def_planner="openai/gpt-5.2"
    def_executor="openai/gpt-5.2-mini"
    def_reviewer="openai/gpt-5.2-mini"
    model_note="Confirme os IDs atuais com /models no TUI."
    ;;
  *)
    def_planner=""
    def_executor=""
    def_reviewer=""
    ;;
esac

MODEL_PLANNER="$(ask MODEL_PLANNER  "Modelo de SPEC-AUTHOR + PLANNER (o mais forte)" "$def_planner")"
MODEL_EXECUTOR="$(ask MODEL_EXECUTOR "Modelo do DEVELOPER (executor)" "$def_executor")"
MODEL_REVIEWER="$(ask MODEL_REVIEWER "Modelo do REVIEWER/TESTER (mais leve)" "$def_reviewer")"

# ═════════════════════════════════════════════════════════
# 4. AGENTES
# ═════════════════════════════════════════════════════════
echo ""; echo "${YELLOW}--- Agentes (papéis SDD + loop) ---${NC}"
agents_sel=()
multiselect AGENTS "Quais agentes instalar?" "spec-author,planner,developer,reviewer,tester,evaluator" agents_sel
if (( ${#agents_sel[@]} == 0 )); then
  agents_sel=(spec-author planner developer reviewer tester evaluator)
  info "Nenhum selecionado — instalando o time completo (SDD + evaluator)"
fi

default_agent=""
for a in "${agents_sel[@]}"; do
  case "$a" in
    spec-author|planner|developer|tester) default_agent="$a"; break ;;
  esac
done
if [[ -z "$default_agent" ]]; then
  agents_sel+=(spec-author)
  default_agent="spec-author"
  warn "Só subagents selecionados — adicionando spec-author como primary/default"
fi

# ═════════════════════════════════════════════════════════
# 5. INSTALAR AGENTES
# ═════════════════════════════════════════════════════════
echo ""
info "Instalando agentes em $AGENTS_DIR ..."

install_agent() {
  local name="$1" model="$2"
  local src="$TPL_DIR/agents/${name}.md.tpl"
  local dst="$AGENTS_DIR/${name}.md"
  [[ -f "$src" ]] || { warn "Template não encontrado: $src — pulando"; return; }
  backup_if_exists "$dst"
  sed -e "s|{{MODEL}}|${model}|g" "$src" > "$dst"
  ok "agent: $name (modelo: $model)"
}

for a in "${agents_sel[@]}"; do
  case "$a" in
    spec-author) install_agent spec-author "$MODEL_PLANNER" ;;
    planner)     install_agent planner "$MODEL_PLANNER" ;;
    developer)   install_agent developer "$MODEL_EXECUTOR" ;;
    reviewer)    install_agent reviewer "$MODEL_REVIEWER" ;;
    tester)      install_agent tester "$MODEL_REVIEWER" ;;
    evaluator)   install_agent evaluator "$MODEL_REVIEWER" ;;
  esac
done

# ═════════════════════════════════════════════════════════
# 6. INSTALAR SKILLS (condicionais por perfil/stack)
# ═════════════════════════════════════════════════════════
echo ""
info "Instalando skills em $SKILLS_DIR ..."

skills_to_install=()

# Núcleo SDD + harness — sempre
skills_to_install+=(spec-writing)
skills_to_install+=(task-breakdown)
skills_to_install+=(testing)
skills_to_install+=(git-workflow)
skills_to_install+=(loop-engineering)
skills_to_install+=(harness-checks)

# Perfil dev / ambos — skills de stack
if [[ "$PROFILE" != "infra" ]]; then
  has "TypeScript/Node.js" "${languages[@]:-}" && skills_to_install+=(typescript-node)
  has "Python" "${languages[@]:-}" && skills_to_install+=(python-fastapi)
  has "C#/.NET" "${languages[@]:-}" && skills_to_install+=(dotnet-api)
  [[ "$FRONTEND" == "React" ]] && skills_to_install+=(react-frontend)
  [[ "$FRONTEND" == "Next.js" ]] && skills_to_install+=(nextjs-fullstack)
fi

# Perfil infra / ambos — SDD aplicado a infra
if [[ "$PROFILE" != "dev" ]]; then
  skills_to_install+=(infra-sdd)
fi

# Docker
[[ "$USE_DOCKER" == "Sim" ]] && skills_to_install+=(docker-dev)

installed_skills=()
for s in "${skills_to_install[@]:-}"; do
  [[ -z "$s" ]] && continue
  src="$TPL_DIR/skills/$s"
  dst="$SKILLS_DIR/$s"
  [[ -d "$src" ]] || { warn "Skill template não encontrada: $s — pulando"; continue; }
  backup_if_exists "$dst"
  rm -rf "$dst"
  cp -a "$src" "$dst"
  if [[ -d "$dst/scripts" ]]; then
    chmod +x "$dst/scripts/"*.sh 2>/dev/null || true
  fi
  installed_skills+=("$s")
  ok "skill: $s"
done

# ═════════════════════════════════════════════════════════
# 7. INSTALAR COMMANDS
# ═════════════════════════════════════════════════════════
echo ""
info "Instalando commands em $COMMANDS_DIR ..."
installed_commands=()
for cmd_file in "$TPL_DIR/commands/"*.md; do
  [[ -e "$cmd_file" ]] || continue
  base="$(basename "$cmd_file")"
  backup_if_exists "$COMMANDS_DIR/$base"
  cp "$cmd_file" "$COMMANDS_DIR/$base"
  installed_commands+=("${base%.md}")
  ok "command: /${base%.md}"
done

# ═════════════════════════════════════════════════════════
# 8. DOCS/SPECS (apenas escopo local)
# ═════════════════════════════════════════════════════════
if [[ -n "$SPECS_DIR" ]]; then
  # README + constitution na raiz de docs/specs
  for f in README.md constitution.md; do
    if [[ ! -f "$SPECS_DIR/$f" ]]; then
      cp "$TPL_DIR/docs/specs/$f" "$SPECS_DIR/$f"
      ok "docs/specs/$f"
    fi
  done
  # TEMPLATE/ com spec.md, plan.md, tasks.md
  if [[ ! -d "$SPECS_DIR/TEMPLATE" ]]; then
    cp -a "$TPL_DIR/docs/specs/TEMPLATE" "$SPECS_DIR/TEMPLATE"
    ok "docs/specs/TEMPLATE/ (spec.md, plan.md, tasks.md)"
  fi
fi

# CONCEPTS.md — referência SDD
if [[ "$SCOPE" == "local" ]]; then
  DOCS_DIR="$TARGET/docs"
  mkdir -p "$DOCS_DIR"
  if [[ ! -f "$DOCS_DIR/CONCEPTS.md" ]]; then
    cp "$TPL_DIR/docs/CONCEPTS.md" "$DOCS_DIR/CONCEPTS.md"
    ok "docs/CONCEPTS.md"
  fi
fi

# ═════════════════════════════════════════════════════════
# 8a. REFERENCES (configs reais como base de conhecimento)
# ═════════════════════════════════════════════════════════
if [[ "$SCOPE" == "local" ]]; then
  REFS_DIR="$TARGET/.opencode/references"
  mkdir -p "$REFS_DIR"
  cp "$TPL_DIR/references/README.md" "$REFS_DIR/README.md"

  mkdir -p "$REFS_DIR/specs"
  [[ "$PROFILE" != "infra" ]] && mkdir -p "$REFS_DIR/api" "$REFS_DIR/tests"
  [[ "$PROFILE" != "dev" ]] && mkdir -p "$REFS_DIR/infra"
  [[ "${USE_DOCKER:-}" == "Sim" ]] && mkdir -p "$REFS_DIR/docker"
  [[ -n "${FRONTEND:-}" && "${FRONTEND}" != "Nenhum" ]] && mkdir -p "$REFS_DIR/frontend"
  [[ -n "${VCS:-}" && "${VCS}" != "Nenhum" ]] && mkdir -p "$REFS_DIR/ci"

  find "$REFS_DIR" -type d -empty -exec touch {}/.gitkeep \;
  ok "references/ criado — cole seus arquivos reais aqui"
fi

# ═════════════════════════════════════════════════════════
# 8b. PLUGINS (enforce de ordem SDD)
# ═════════════════════════════════════════════════════════
echo ""
info "Instalando plugins ..."
if [[ "$SCOPE" == "global" ]]; then
  PLUGINS_DIR="$TARGET/plugins"
else
  PLUGINS_DIR="$TARGET/.opencode/plugins"
fi
mkdir -p "$PLUGINS_DIR"
for plugin_file in "$TPL_DIR/plugins/"*.ts; do
  [[ -e "$plugin_file" ]] || continue
  pbase="$(basename "$plugin_file")"
  backup_if_exists "$PLUGINS_DIR/$pbase"
  cp "$plugin_file" "$PLUGINS_DIR/$pbase"
  ok "plugin: ${pbase%.ts}"
done

# ═════════════════════════════════════════════════════════
# 8c. HARNESS (registry de checks determinísticos) — só local
# ═════════════════════════════════════════════════════════
if [[ "$SCOPE" == "local" ]]; then
  echo ""
  info "Instalando harness (checks determinísticos) ..."
  HARNESS_DIR="$TARGET/.opencode/harness"
  backup_if_exists "$HARNESS_DIR"
  rm -rf "${HARNESS_DIR:?}/lib" "${HARNESS_DIR:?}/checks"
  mkdir -p "$HARNESS_DIR/state"
  cp -a "$TPL_DIR/harness/lib" "$HARNESS_DIR/lib"
  cp -a "$TPL_DIR/harness/checks" "$HARNESS_DIR/checks"
  cp "$TPL_DIR/harness/registry.json" "$HARNESS_DIR/registry.json"
  cp "$TPL_DIR/harness/README.md" "$HARNESS_DIR/README.md"
  chmod +x "$HARNESS_DIR/checks/"*.sh 2>/dev/null || true
  if [[ ! -f "$HARNESS_DIR/state/current.json" ]]; then
    printf '{\n  "phase": "idle",\n  "spec": "",\n  "updatedAt": ""\n}\n' \
      > "$HARNESS_DIR/state/current.json"
  fi
  ok "harness/ instalado (registry + checks + lib + state)"
fi

# ═════════════════════════════════════════════════════════
# 9. GERAR opencode.json
# ═════════════════════════════════════════════════════════
echo ""
info "Gerando $CONFIG_FILE ..."

cfg='{"$schema":"https://opencode.ai/config.json"}'
cfg="$(jq --arg d "$default_agent" '. + {default_agent: $d, mcp: {}}' <<< "$cfg")"

mcps_installed=()

# GitHub MCP
if [[ "$VCS" == "GitHub" ]]; then
  cfg="$(jq '.mcp.github = {
    type: "local",
    command: ["npx", "-y", "@anthropic/github-mcp-server"],
    enabled: true
  }' <<< "$cfg")"
  mcps_installed+=("github")
fi

# AWS MCP (perfil infra/ambos com AWS)
if has "AWS" "${clouds[@]:-}"; then
  cfg="$(jq '.mcp.aws = {
    type: "local",
    command: ["uvx", "awslabs.aws-api-mcp-server@latest"],
    enabled: true
  }' <<< "$cfg")"
  mcps_installed+=("aws")
fi

# Kubernetes MCP (opt-in, desabilitado por padrão)
if [[ "$CONTAINER_ORCH" == "Kubernetes" || "$CONTAINER_ORCH" == "Kubernetes+ECS" ]]; then
  cfg="$(jq '.mcp.kubernetes = {
    type: "local",
    command: ["npx", "-y", "kubernetes-mcp-server@latest"],
    enabled: false
  }' <<< "$cfg")"
  mcps_installed+=("kubernetes (opt-in)")
fi

# Context7 — documentação de libs
cfg="$(jq '.mcp.context7 = {
  type: "local",
  command: ["npx", "-y", "@upstash/context7-mcp@latest"],
  enabled: true
}' <<< "$cfg")"
mcps_installed+=("context7")

backup_if_exists "$CONFIG_FILE"
jq . <<< "$cfg" > "$CONFIG_FILE"

jq empty "$CONFIG_FILE" || { err "JSON inválido gerado — abortando"; exit 1; }
ok "Config válida: $CONFIG_FILE"

# ═════════════════════════════════════════════════════════
# 10. GERAR AGENTS.MD
# ═════════════════════════════════════════════════════════
echo ""
info "Gerando $AGENTS_MD ..."
backup_if_exists "$AGENTS_MD"

cat <<'HDR' > "$AGENTS_MD"
# Convenções do projeto — SDD + Harness + Loop Engineering

> Gerado pelo setup-opencode-harness. Carregado em toda sessão.
> Mantenha ENXUTO: detalhes vão nas skills (carregadas sob demanda).
>
> Princípio central: **a spec é a fonte da verdade** e o **harness impõe** o
> processo. Cada regra verificável é um check (script com exit code) que roda
> ANTES de cada ação do agente. Se você for bloqueado, leia a mensagem do
> check — ela diz exatamente o que falta.

HDR

{
  echo "## Agentes (papéis — alterne com Tab, invoque subagent com @)"
  echo ""
  for a in "${agents_sel[@]}"; do
    case "$a" in
      spec-author) printf -- '- `@spec-author` — escreve specs (o quê/por quê + acceptance criteria) em docs/specs/. Nunca implementa.\n' ;;
      planner)     printf -- '- `@planner` — transforma spec aprovada em plano técnico (plan.md) e tarefas (tasks.md).\n' ;;
      developer)   printf -- '- `@developer` — implementa as tasks aprovadas. Cada mudança rastreia para a spec.\n' ;;
      reviewer)    printf -- '- `@reviewer` — code review read-only: valida implementação vs acceptance criteria (subagent).\n' ;;
      tester)      printf -- '- `@tester` — gera testes a partir dos acceptance criteria da spec.\n' ;;
      evaluator)   printf -- '- `@evaluator` — julga cada AC PASS/FAIL e fecha o loop evaluator-optimizer (subagent).\n' ;;
    esac
  done
  echo ""

  echo "## Perfil & Stack"
  echo ""
  printf -- '- Perfil: `%s`\n' "$PROFILE"
  if (( ${#languages[@]} > 0 )); then
    printf -- '- Backend: '
    printf '%s, ' "${languages[@]}" | sed 's/, $/\n/'
  fi
  [[ -n "$FRAMEWORK_BACKEND" && "$FRAMEWORK_BACKEND" != "Nenhum" ]] && printf -- '- Framework: `%s`\n' "$FRAMEWORK_BACKEND"
  [[ "$FRONTEND" != "Nenhum" ]] && printf -- '- Frontend: `%s`\n' "$FRONTEND"
  if (( ${#dbs[@]} > 0 )); then
    printf -- '- Banco(s): '
    printf '%s, ' "${dbs[@]}" | sed 's/, $/\n/'
  fi
  [[ "$ORM" != "Nenhum" ]] && printf -- '- ORM: `%s`\n' "$ORM"
  if (( ${#clouds[@]} > 0 )); then
    printf -- '- Cloud(s): '
    printf '%s, ' "${clouds[@]}" | sed 's/, $/\n/'
  fi
  [[ "$IAC" != "Nenhum" ]] && printf -- '- IaC: `%s`\n' "$IAC"
  [[ "$CONTAINER_ORCH" != "Nenhum" ]] && printf -- '- Orquestração: `%s`\n' "$CONTAINER_ORCH"
  [[ "$USE_DOCKER" == "Sim" ]] && printf -- '- Docker: Sim\n'
  echo ""

  if (( ${#installed_skills[@]} > 0 )); then
    echo "## Skills instaladas (carregam sob demanda)"
    echo ""
    for s in "${installed_skills[@]}"; do
      printf -- '- `%s`\n' "$s"
    done
    echo ""
  fi

  if (( ${#mcps_installed[@]} > 0 )); then
    echo "## MCPs configurados"
    echo ""
    for m in "${mcps_installed[@]}"; do
      printf -- '- %s\n' "$m"
    done
    echo ""
  fi

  echo "## Modelos"
  echo ""
  printf -- '- spec-author / planner: `%s`\n' "$MODEL_PLANNER"
  printf -- '- developer: `%s`\n' "$MODEL_EXECUTOR"
  printf -- '- reviewer / tester: `%s`\n' "$MODEL_REVIEWER"
  echo ""
} >> "$AGENTS_MD"

cat <<'FTR' >> "$AGENTS_MD"
## ⛔ Fluxo SDD + Harness (IMPOSTO por agentes + harness)

A ordem abaixo é OBRIGATÓRIA. Gates humanos nas aprovações; gates de máquina
(harness) em cada escrita de arquivo.

```
 spec ─▶ clarify ─▶ [HUMANO] ─▶ plan+tasks ─▶ analyze ─▶ [HUMANO] ─▶ implement ─▶ evaluate ─▶ PR
   │        │                      │             │                      │            │ (loop)
@spec-author│                  @planner          │                  @developer   @evaluator
        /clarify              /gen-plan        /analyze            /implement-spec
   └──────── gates do harness rodam automaticamente em cada write/edit ────────┘
```

### Artefatos (vivem em docs/specs/NNNN-slug/)

| Arquivo | Responde | Quem escreve | Gate |
|---|---|---|---|
| `spec.md` | O QUÊ e POR QUÊ (requisitos + acceptance criteria) | @spec-author | humano aprova → `Approved` |
| `plan.md` | COMO (arquitetura, decisões técnicas, trade-offs) | @planner | humano aprova → `Approved` |
| `tasks.md` | Passos ordenados e testáveis | @planner | — |

### Harness — gates de máquina (`.opencode/harness/`)

Rodam ANTES de cada tool call. Falhou = a ação é **bloqueada** com a mensagem
do check. A MESMA lista roda em `/validate-all` e na CI.

| Check | Modo | Bloqueia quando |
|---|---|---|
| `spec-exists` | gate | escreve código de produção sem nenhuma spec |
| `spec-approved` | gate | implementa com spec/plano da spec ativa não aprovados |
| `trace-comment` | gate | código novo sem `Spec: docs/specs/NNNN-...` no topo |
| `no-secrets` | gate | secret hardcoded (AWS key, PEM, token, credencial) |
| `ac-coverage` | audit | AC sem task (rodado por /analyze, /validate-all) |
| `task-has-test` | audit | task sem teste (rodado por /analyze, /validate-all) |

Adicionar uma regra = um arquivo em `.opencode/harness/checks/` + entrada no
`registry.json`. Zero mudança no plugin. Veja `.opencode/harness/README.md`.

### Loop evaluator-optimizer

Após implementar, `@evaluator` julga cada AC PASS/FAIL. Se ITERAR: corrige os
gaps e reavalia. Se ESCALAR (mesmo gap após 3 rodadas, ou spec errada): PARA e
chama o humano. Nunca itere indefinidamente.

### Commands

`/new-spec` `/clarify` `/gen-plan` `/gen-tasks` `/analyze` `/checklist`
`/implement-spec` `/converge` `/trace` `/why` `/spec-status` `/harness-status`
`/validate-all`

### Quando uma spec é leve (fast-track)

Mudança trivial (bug fix com causa clara, ajuste de config, < 50 linhas):
spec mínima de uma seção (`spec.md` com Contexto + Acceptance Criteria), pula
`plan.md`, vai direto pra `tasks.md`. Mas SEMPRE existe uma spec (o gate
`spec-exists` cobra isso).

## Regras do projeto

- **Sem spec = sem código** — imposto pelo gate `spec-exists`
- **Todo código rastreia** — `Spec: docs/specs/NNNN` (gate `trace-comment`)
- **Código novo = teste novo** — derivado dos acceptance criteria
- **Validate antes de commitar**: `/validate-all` (lint, type-check, testes, audits)
- **Secrets**: nunca hardcoded (gate `no-secrets`), nunca em logs, nunca commitados
- **Conventional Commits**: `feat(scope): msg [spec: NNNN]`
- **PRs pequenos**: 1 spec = 1 PR sempre que possível

## Política de tool use

- NUNCA afirme o estado do código sem ler o arquivo antes
- NUNCA invente flags de CLI: confirme com `--help`
- Siga os workflows das skills passo a passo
- Se um gate do harness bloquear, leia a mensagem — ela diz o que falta
- Em dúvida, PARE e pergunte — não preencha lacunas com suposição
FTR

ok "AGENTS.md gerado"

# ═════════════════════════════════════════════════════════
# 11. RESUMO FINAL
# ═════════════════════════════════════════════════════════
echo ""
echo "${GREEN}╔══════════════════════════════════════╗${NC}"
echo "${GREEN}║        Setup concluído! 🎉           ║${NC}"
echo "${GREEN}╚══════════════════════════════════════╝${NC}"
echo ""

echo "Instalado em: ${CYAN}$TARGET${NC}"
echo ""
echo "${YELLOW}Agentes:${NC}"
for a in "${agents_sel[@]}"; do
  case "$a" in
    spec-author) echo "  @spec-author — escreve specs (modelo: $MODEL_PLANNER)" ;;
    planner)     echo "  @planner     — plano + tasks (modelo: $MODEL_PLANNER)" ;;
    developer)   echo "  @developer   — implementa (modelo: $MODEL_EXECUTOR)" ;;
    reviewer)    echo "  @reviewer    — revisa (modelo: $MODEL_REVIEWER)" ;;
    tester)      echo "  @tester      — testa (modelo: $MODEL_REVIEWER)" ;;
    evaluator)   echo "  @evaluator   — mede AC PASS/FAIL, loop (modelo: $MODEL_REVIEWER)" ;;
  esac
done

if (( ${#installed_skills[@]} > 0 )); then
  echo ""
  echo "${YELLOW}Skills:${NC}"
  for s in "${installed_skills[@]}"; do echo "  $s"; done
fi

if (( ${#installed_commands[@]} > 0 )); then
  echo ""
  echo "${YELLOW}Commands:${NC}"
  for c in "${installed_commands[@]}"; do echo "  /$c"; done
fi

if (( ${#mcps_installed[@]} > 0 )); then
  echo ""
  echo "${YELLOW}MCPs:${NC}"
  for m in "${mcps_installed[@]}"; do echo "  $m"; done
fi

if [[ "$SCOPE" == "local" ]]; then
  echo ""
  echo "${YELLOW}Harness:${NC} .opencode/harness/ (registry + checks + state)"
  echo "  gates: spec-exists, spec-approved, trace-comment, no-secrets"
  echo "  audits: ac-coverage, task-has-test (rodam em /analyze e /validate-all)"
  echo "  adicionar regra: veja .opencode/harness/README.md"
fi

if [[ -n "$model_note" ]]; then
  echo ""
  echo "${YELLOW}Nota sobre modelos:${NC}"
  echo "  $model_note"
fi

echo ""
echo "Próximo passo: abra o ${CYAN}opencode${NC} e comece pelo fluxo SDD + harness:"
echo "  - /new-spec       cria a spec da feature (@spec-author preenche)"
echo "  - /clarify        remove ambiguidades da spec"
echo "  - (humano aprova a spec)"
echo "  - /gen-plan       gera plan.md + tasks.md (@planner)"
echo "  - /analyze        consistência spec↔plan↔tasks (matriz de cobertura)"
echo "  - (humano aprova o plano)"
echo "  - /implement-spec implementa task a task (@developer) — gates do harness ativos"
echo "  - @evaluator      mede cada AC (PASS/FAIL) e fecha o loop"
echo "  - /harness-status vê fase do loop + gates ativos"
echo "  - /validate-all   antes de commitar (inclui audits do harness)"
echo ""
echo "${YELLOW}Dica:${NC} se o modelo der erro ou carregar outro, confirme os IDs com: ${GREEN}opencode models opencode${NC}"
echo ""
