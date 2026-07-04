---
name: dotnet-api
description: >
  Desenvolvimento de APIs com .NET (C#): Minimal APIs ou Controllers,
  Entity Framework, testes com xUnit. Invocar para qualquer trabalho
  com .NET/C#.
---

# .NET API (C#)

## Setup de projeto — checklist

- [ ] .NET 8+ com Minimal API (ou Controllers se projeto existente)
- [ ] `Directory.Build.props` com `<TreatWarningsAsErrors>true</TreatWarningsAsErrors>`
- [ ] Analyzers: `dotnet-format`, StyleCop ou SonarAnalyzer
- [ ] `.editorconfig` padronizado
- [ ] `.csproj` com `<Nullable>enable</Nullable>` e `<ImplicitUsings>enable</ImplicitUsings>`
- [ ] Lockfile: `dotnet restore --use-lock-file` + commitar `packages.lock.json`

## Padrões obrigatórios

### Estrutura de projeto
```
src/
  Api/                    # Projeto principal (Minimal API)
    Program.cs
    Endpoints/            # Endpoints agrupados por domínio
    Services/
    Repositories/
    Models/
    Middleware/
  Domain/                 # Entidades e interfaces (sem dependências)
  Infrastructure/         # EF, clients HTTP, implementações
tests/
  Api.Tests/
  Domain.Tests/
```

### Minimal API — endpoints
```csharp
// ✅ Endpoints agrupados com extension method
public static class UserEndpoints
{
    public static void MapUserEndpoints(this IEndpointRouteBuilder app)
    {
        var group = app.MapGroup("/users").WithTags("Users");

        group.MapPost("/", CreateUser)
             .WithName("CreateUser")
             .Produces<UserResponse>(201)
             .ProducesValidationProblem();

        group.MapGet("/{id:int}", GetUser)
             .WithName("GetUser")
             .Produces<UserResponse>()
             .ProducesProblem(404);
    }

    private static async Task<IResult> CreateUser(
        CreateUserRequest request,
        IUserService service,
        CancellationToken ct)
    {
        var user = await service.CreateAsync(request, ct);
        return Results.Created($"/users/{user.Id}", user);
    }
}
```

### Validação de input
```csharp
// ✅ FluentValidation
public class CreateUserValidator : AbstractValidator<CreateUserRequest>
{
    public CreateUserValidator()
    {
        RuleFor(x => x.Name).NotEmpty().MaximumLength(255);
        RuleFor(x => x.Email).NotEmpty().EmailAddress();
        RuleFor(x => x.Age).GreaterThan(0).When(x => x.Age.HasValue);
    }
}
```

### Configuração tipada
```csharp
// ✅ Options pattern — fail fast no startup
public class DatabaseOptions
{
    public const string Section = "Database";
    public required string ConnectionString { get; init; }
    public int MaxRetries { get; init; } = 3;
}

// No Program.cs:
builder.Services.AddOptionsWithValidateOnStart<DatabaseOptions>()
    .BindConfiguration(DatabaseOptions.Section)
    .ValidateDataAnnotations();
```

### Testes com xUnit
```csharp
public class UserServiceTests
{
    [Fact]
    public async Task Create_WithValidData_ReturnsUser()
    {
        var repo = Substitute.For<IUserRepository>();
        var service = new UserService(repo);

        var result = await service.CreateAsync(
            new CreateUserRequest("Ada", "ada@test.com"), CancellationToken.None);

        Assert.Equal("Ada", result.Name);
        await repo.Received(1).AddAsync(Arg.Any<User>(), Arg.Any<CancellationToken>());
    }
}
```

## Workflow de validação

```bash
dotnet format --verify-no-changes     # format check
dotnet build --warnaserrors           # build (warnings = errors)
dotnet test --no-build -v minimal    # testes
```

## Pegadinhas comuns

- .NET 8+ em containers: porta padrão é 8080 (non-root), não 80
- `HttpClient.BaseAddress` DEVE terminar com `/`; path do request NÃO começa com `/`
- Env vars nested em containers: use `__` (double underscore) como separador
- `AddScoped` para DbContext; `AddSingleton` para HttpClient factory
- `CancellationToken` em todo método async — propagar sempre
- `IAsyncDisposable`: use `await using` em vez de `using`
