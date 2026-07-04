---
name: testing
description: >
  Práticas de teste: unitário, integração, e2e. Frameworks, patterns,
  mocks, fixtures. Invocar quando o foco for escrever ou melhorar testes.
---

# Testing

## Princípios universais (qualquer linguagem/framework)

### Nomenclatura
```
describe('<Unidade sendo testada>')
  it('should <comportamento esperado> when <condição>')
```
Exemplo: `it('should return 404 when user does not exist')`

### AAA — Arrange, Act, Assert
```
Arrange: prepara dados e dependências
Act:     executa a ação sendo testada (UMA ação)
Assert:  verifica o resultado (UM conceito lógico)
```

### Pirâmide de testes
```
         /  E2E  \          Poucos, lentos, frágeis
        /----------\
       / Integração \       Quantidade moderada
      /----------------\
     /    Unitários     \   Muitos, rápidos, estáveis
    /--------------------\
```

## Por framework

### Vitest / Jest (TypeScript/JavaScript)
```typescript
import { describe, it, expect, vi, beforeEach } from 'vitest';

describe('UserService', () => {
  let service: UserService;
  let mockRepo: MockProxy<UserRepository>;

  beforeEach(() => {
    mockRepo = mock<UserRepository>();
    service = new UserService(mockRepo);
  });

  it('should create user with hashed password', async () => {
    mockRepo.save.mockResolvedValue({ id: '1', name: 'Ada' });

    const result = await service.create({ name: 'Ada', password: '123456' });

    expect(result.name).toBe('Ada');
    expect(mockRepo.save).toHaveBeenCalledWith(
      expect.objectContaining({ name: 'Ada' }),
    );
    // Verifica que a senha foi hasheada (não armazenada em texto)
    const savedArg = mockRepo.save.mock.calls[0][0];
    expect(savedArg.password).not.toBe('123456');
  });
});
```

### pytest (Python)
```python
import pytest
from unittest.mock import AsyncMock

@pytest.fixture
def user_service(mock_repo):
    return UserService(repo=mock_repo)

@pytest.fixture
def mock_repo():
    repo = AsyncMock(spec=UserRepository)
    repo.save.return_value = User(id=1, name="Ada")
    return repo

@pytest.mark.anyio
async def test_create_user(user_service, mock_repo):
    result = await user_service.create(CreateUser(name="Ada", email="ada@test.com"))
    assert result.name == "Ada"
    mock_repo.save.assert_called_once()
```

### xUnit (.NET)
```csharp
public class UserServiceTests : IAsyncLifetime
{
    private readonly IUserRepository _repo = Substitute.For<IUserRepository>();
    private readonly UserService _sut;

    public UserServiceTests() => _sut = new UserService(_repo);

    [Fact]
    public async Task Create_WithValidData_SavesAndReturnsUser()
    {
        _repo.AddAsync(Arg.Any<User>(), Arg.Any<CancellationToken>())
             .Returns(new User { Id = 1, Name = "Ada" });

        var result = await _sut.CreateAsync(
            new CreateUserRequest("Ada", "ada@test.com"), CancellationToken.None);

        Assert.Equal("Ada", result.Name);
        await _repo.Received(1).AddAsync(Arg.Any<User>(), Arg.Any<CancellationToken>());
    }
}
```

## Anti-patterns (NUNCA faça)

- ❌ Teste que depende de ordem de execução
- ❌ Teste que acessa rede/API real sem mock
- ❌ Teste com `sleep`/`delay` fixo (use polling/waitFor)
- ❌ Teste que testa implementação interna (mock de método privado)
- ❌ Assertion genérica: `expect(result).toBeTruthy()` — assertar o valor real
- ❌ Fixture com dados genéricos: `"test"`, `"abc"`, `123` — use dados realistas
- ❌ Teste com 10+ asserts — dividir em testes focados

## Quando usar mock vs real

| Dependência | Mock? | Motivo |
|---|---|---|
| Banco de dados | Integração: real (container). Unitário: mock | Testes de integração pegam bugs de query |
| HTTP client | Quase sempre mock | Rede é lenta e instável |
| File system | Mock na maioria | Exceto testes de I/O real |
| Clock/Date | Sempre mock | Testes devem ser determinísticos |
| Logger | Geralmente não mockar | Exceto se testando o que loga |
