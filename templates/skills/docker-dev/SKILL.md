---
name: docker-dev
description: >
  Dockerfile e docker-compose para ambientes de desenvolvimento e
  build de produção. Multi-stage builds, boas práticas de imagem.
  Invocar para qualquer trabalho com Docker em projetos de dev.
---

# Docker para Desenvolvimento

## Dockerfile — multi-stage build (padrão obrigatório)

### Node.js / TypeScript
```dockerfile
# ── Build ──
FROM node:22-alpine AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --ignore-scripts
COPY . .
RUN npm run build

# ── Production ──
FROM node:22-alpine AS production
RUN apk add --no-cache tini
WORKDIR /app
ENV NODE_ENV=production
COPY --from=build /app/dist ./dist
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/package.json ./
USER node
EXPOSE 3000
ENTRYPOINT ["tini", "--"]
CMD ["node", "dist/main.js"]
```

### Python / FastAPI
```dockerfile
FROM python:3.12-slim AS base
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1
WORKDIR /app

FROM base AS builder
RUN pip install --no-cache-dir uv
COPY pyproject.toml uv.lock ./
RUN uv sync --frozen --no-dev
COPY src/ src/

FROM base AS production
COPY --from=builder /app/.venv .venv
COPY --from=builder /app/src src
ENV PATH="/app/.venv/bin:$PATH"
USER nobody
EXPOSE 8000
CMD ["uvicorn", "src.app.main:app", "--host", "0.0.0.0", "--port", "8000"]
```

### .NET
```dockerfile
FROM mcr.microsoft.com/dotnet/sdk:8.0 AS build
WORKDIR /src
COPY *.csproj ./
RUN dotnet restore
COPY . .
RUN dotnet publish -c Release -o /app/publish --no-restore

FROM mcr.microsoft.com/dotnet/aspnet:8.0 AS production
WORKDIR /app
COPY --from=build /app/publish .
USER app
EXPOSE 8080
ENTRYPOINT ["dotnet", "Api.dll"]
```

## docker-compose.yml para desenvolvimento

```yaml
services:
  app:
    build:
      context: .
      target: build        # usa stage de build (com devDependencies)
    volumes:
      - .:/app
      - /app/node_modules  # não sobrescreve node_modules do container
    ports:
      - "3000:3000"
    environment:
      - DATABASE_URL=postgresql://dev:dev@db:5432/devdb
    depends_on:
      db:
        condition: service_healthy

  db:
    image: postgres:16-alpine
    environment:
      POSTGRES_USER: dev
      POSTGRES_PASSWORD: dev
      POSTGRES_DB: devdb
    ports:
      - "5432:5432"
    volumes:
      - pgdata:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U dev"]
      interval: 5s
      timeout: 3s
      retries: 5

volumes:
  pgdata:
```

## Checklist de segurança (hadolint + trivy)

- [ ] Imagem base específica (tag exata ou SHA, NUNCA `:latest`)
- [ ] `USER` non-root na imagem final
- [ ] Multi-stage: não copiar devDependencies / ferramentas de build
- [ ] `.dockerignore` com: `.git`, `node_modules`, `.env`, `*.md`, `tests/`
- [ ] Sem secrets no Dockerfile (ARG/ENV com senhas = PROIBIDO)
- [ ] `COPY` específico (não `COPY . .` sem .dockerignore)

## Validação

```bash
hadolint Dockerfile
docker build -t app:local .
trivy image --severity HIGH,CRITICAL app:local
```

## Pegadinhas

- .NET 8+ non-root: porta padrão 8080 (não 80). `EXPOSE 8080`
- Node `npm ci` vs `npm install`: CI usa `ci` (respeita lockfile exato)
- Python: `--no-cache-dir` no pip evita cache desnecessário na imagem
- Alpine: pode ter incompatibilidades com binários glibc (bcrypt, sharp)
  — use `-slim` do Debian se tiver problemas
