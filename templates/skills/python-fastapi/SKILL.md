---
name: python-fastapi
description: >
  Desenvolvimento de APIs com Python e FastAPI: endpoints, modelos
  Pydantic, async, testes com pytest. Invocar para qualquer trabalho
  com Python/FastAPI.
---

# Python + FastAPI

## Setup de projeto — checklist

- [ ] `pyproject.toml` como source of truth (não setup.py/setup.cfg)
- [ ] Dependências pinadas: `uv.lock` ou `requirements.txt` com hashes
- [ ] Ruff configurado (lint + format — substitui flake8/black/isort)
- [ ] mypy com `strict = true` (ou pyright)
- [ ] `.python-version` com versão pinada
- [ ] Scripts: `dev`, `test`, `lint`, `typecheck` no Makefile ou pyproject

## Padrões obrigatórios

### Estrutura de projeto
```
src/
  app/
    main.py              # FastAPI app + startup
    config.py            # Settings (Pydantic BaseSettings)
    api/
      routes/            # Routers agrupados por domínio
      dependencies.py    # Dependency injection
    models/              # SQLAlchemy / Pydantic models
    services/            # Lógica de negócio
    repositories/        # Acesso a dados
tests/
  conftest.py
  test_*.py
```

### Validação com Pydantic
```python
from pydantic import BaseModel, Field, EmailStr

class CreateUser(BaseModel):
    name: str = Field(..., min_length=1, max_length=255)
    email: EmailStr
    age: int | None = Field(default=None, gt=0)

# No endpoint — validação é automática pelo FastAPI:
@router.post("/users", status_code=201)
async def create_user(payload: CreateUser) -> UserResponse:
    return await user_service.create(payload)
```

### Configuração via env
```python
from pydantic_settings import BaseSettings

class Settings(BaseSettings):
    database_url: str
    redis_url: str = "redis://localhost:6379"
    debug: bool = False
    port: int = 8000

    model_config = {"env_file": ".env", "env_file_encoding": "utf-8"}

settings = Settings()  # falha no boot se variável obrigatória falta
```

### Tratamento de erros
```python
from fastapi import HTTPException, Request
from fastapi.responses import JSONResponse

class AppError(Exception):
    def __init__(self, message: str, status_code: int, code: str):
        self.message = message
        self.status_code = status_code
        self.code = code

@app.exception_handler(AppError)
async def app_error_handler(request: Request, exc: AppError) -> JSONResponse:
    return JSONResponse(
        status_code=exc.status_code,
        content={"error": exc.code, "message": exc.message},
    )
```

### Dependency Injection
```python
from typing import Annotated
from fastapi import Depends

async def get_db() -> AsyncGenerator[AsyncSession, None]:
    async with async_session() as session:
        yield session

DbSession = Annotated[AsyncSession, Depends(get_db)]

@router.get("/users/{user_id}")
async def get_user(user_id: int, db: DbSession) -> UserResponse:
    user = await user_repo.get(db, user_id)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return user
```

### Testes com pytest
```python
import pytest
from httpx import AsyncClient, ASGITransport
from app.main import app

@pytest.fixture
async def client():
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as ac:
        yield ac

@pytest.mark.anyio
async def test_create_user(client: AsyncClient):
    response = await client.post("/users", json={"name": "Ada", "email": "ada@test.com"})
    assert response.status_code == 201
    data = response.json()
    assert data["name"] == "Ada"
    assert "id" in data
```

## Workflow de validação

```bash
ruff check .                    # lint
ruff format --check .           # format check
mypy src/                       # type-check
pytest --tb=short -q            # testes
```

## Pegadinhas comuns

- `async def` sem `await` dentro = roda síncrono, bloqueia event loop
- SQLAlchemy async: use `AsyncSession`, NUNCA `Session` com FastAPI async
- `BaseSettings` mudou: a partir do Pydantic v2, use `pydantic-settings`
- Testes com DB: use transações com rollback, não recrie o schema a cada teste
- `datetime.utcnow()` é deprecated no Python 3.12+; use `datetime.now(UTC)`
