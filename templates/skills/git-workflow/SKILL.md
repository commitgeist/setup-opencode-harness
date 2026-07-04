---
name: git-workflow
description: >
  Workflow Git para desenvolvimento: branching, commits convencionais,
  PRs, code review. Invocar para padronizar fluxo Git no projeto.
---

# Git Workflow

## Branching model (trunk-based simplificado)

```
main ─────────────────────────────────────────────── (sempre deployável)
  ├── feature/add-user-endpoint ──── merge via PR
  ├── fix/login-validation-error ─── merge via PR
  └── chore/update-dependencies ──── merge via PR
```

- `main` = branch de produção, protegida (requer PR + review)
- Branches curtas: ideal < 2 dias. Branch longa = problema.
- Prefixos: `feature/`, `fix/`, `chore/`, `refactor/`, `docs/`

## Conventional Commits

```
<tipo>(<escopo>): <descrição curta>

<corpo opcional>

<footer opcional>
```

### Tipos
| Tipo | Quando usar |
|---|---|
| `feat` | Nova funcionalidade |
| `fix` | Correção de bug |
| `refactor` | Refatoração (sem mudar comportamento) |
| `test` | Adicionar/corrigir testes |
| `docs` | Documentação |
| `chore` | Build, deps, config, CI |
| `perf` | Melhoria de performance |

### Exemplos
```
feat(users): add email verification endpoint
fix(auth): validate token expiration before decode
refactor(api): extract validation middleware
test(users): add integration tests for create endpoint
chore(deps): update typescript to 5.5
```

### Regras
- Primeira linha: imperativo, lowercase, sem ponto final, max 72 chars
- Corpo: explica O QUE e POR QUÊ (não COMO — o diff mostra como)
- Breaking change: `feat(api)!: rename /users to /accounts` ou footer `BREAKING CHANGE:`

## PR checklist

```markdown
## O que muda
<descrição concisa>

## Como testar
1. <passo>
2. <passo>

## Checklist
- [ ] Testes passando (`npm test`)
- [ ] Lint passando (`npm run lint`)
- [ ] Type-check passando (`npx tsc --noEmit`)
- [ ] Sem secrets hardcoded
- [ ] Documentação atualizada (se API mudou)
```

## Comandos úteis

```bash
# Ver o que mudou antes de commitar
git diff --stat
git diff --cached        # staged

# Commit interativo (escolher hunks)
git add -p

# Rebase interativo (limpar commits antes do PR)
git rebase -i HEAD~3

# Atualizar branch com main (preferir rebase sobre merge)
git fetch origin
git rebase origin/main

# Desfazer último commit (mantém mudanças)
git reset --soft HEAD~1
```

## Anti-patterns

- ❌ Commit com mensagem `"fix"`, `"wip"`, `"asdf"` — reescreva antes do PR
- ❌ Push direto na main — sempre via PR
- ❌ Merge commit de main na branch — use rebase
- ❌ PR com 50+ arquivos — divida em PRs menores
- ❌ `.env` commitado — deve estar no `.gitignore`
- ❌ `git add .` sem revisar — use `git add -p` ou `git diff --cached`
