---
description: Rodar todas as validações aplicáveis nos arquivos modificados (pré-PR)
---

Você vai validar os arquivos modificados antes de um PR. Siga os passos:

1. Execute `git status --short` e `git diff --name-only HEAD` para
   listar os arquivos modificados/novos.
2. Confira a rastreabilidade SDD: os arquivos de produção novos têm o
   comentário `Spec: docs/specs/NNNN-...` no topo? Se algum não tiver,
   registre como AVISO (pode ser arquivo de teste/config, que é isento).
2a. Rode os checks AUDIT do harness (a MESMA fonte de verdade dos gates
   e da CI) e capture a saída:
   ```bash
   bash .opencode/harness/checks/50-ac-coverage.sh    # AC sem task
   bash .opencode/harness/checks/60-task-has-test.sh  # task sem teste
   ```
   Falha em check audit = BLOQUEADOR (não é só estilo).
3. Identifique a stack do projeto:
   - `package.json` + `tsconfig.json` → Node.js/TypeScript
   - `pyproject.toml` ou `requirements.txt` → Python
   - `*.csproj` ou `*.sln` → .NET
   - `go.mod` → Go
   - `*.tf` → Terraform
   - `Dockerfile` → Docker
4. Para cada stack detectada, rode as validações:

   **TypeScript/Node.js:**
   ```bash
   npx tsc --noEmit                    # type-check
   npx eslint . --max-warnings=0       # lint (ou npx biome check .)
   npx vitest run                      # testes (ou npx jest)
   ```

   **Python:**
   ```bash
   ruff check .                        # lint
   ruff format --check .               # format
   mypy src/                           # type-check (ou pyright)
   pytest --tb=short -q                # testes
   ```

   **.NET:**
   ```bash
   dotnet format --verify-no-changes   # format
   dotnet build --warnaserrors         # build
   dotnet test --no-build -v minimal   # testes
   ```

   **Go:**
   ```bash
   go vet ./...                        # vet
   golangci-lint run                   # lint
   go test ./... -short                # testes
   ```

   **Terraform:**
   ```bash
   terraform fmt -check -recursive     # format
   terraform validate                  # validação
   tflint                              # lint
   ```

   **Docker:**
   ```bash
   hadolint Dockerfile                 # lint
   ```

5. Se alguma ferramenta não estiver instalada, registre como AVISO e
   continue com as demais — não invente o resultado.
6. Reporte no formato:

```
# Validação pré-PR
## Stack detectada: <stack>
## Rastreabilidade SDD: ✅ ok | ⚠️ N arquivos sem referência de spec
## Harness audit: ac-coverage <ok/falhou> | task-has-test <ok/falhou>
## Arquivos analisados: N
## ✅ Passou: ...
## ⚠️ Avisos: ...
## ❌ Falhou: ... (com output do erro)
## Veredito: pronto pra PR? Sim/Não
```

NÃO corrija nada automaticamente. Só reporte.
