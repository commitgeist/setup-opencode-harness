---
name: typescript-node
description: >
  Desenvolvimento backend com TypeScript e Node.js: APIs REST, serviços,
  bibliotecas. Convenções de projeto, padrões, validação e testes.
  Invocar para qualquer trabalho com TypeScript/Node.js.
---

# TypeScript + Node.js

## Setup de projeto — checklist

- [ ] `tsconfig.json` com `strict: true` (nunca relaxe sem justificativa)
- [ ] ESLint + Prettier configurados (ou Biome como alternativa)
- [ ] Scripts npm padronizados: `dev`, `build`, `test`, `lint`, `typecheck`
- [ ] `.nvmrc` ou `engines` no package.json com versão Node pinada
- [ ] `package-lock.json` commitado (nunca no .gitignore)

## Padrões obrigatórios

### Imports
```typescript
// ✅ Path aliases configurados no tsconfig
import { UserService } from '@/services/user.service';
import type { User } from '@/types/user';

// ❌ NUNCA: caminhos relativos profundos
import { UserService } from '../../../services/user.service';
```

### Tratamento de erros
```typescript
// ✅ Erros tipados e explícitos
class AppError extends Error {
  constructor(
    message: string,
    public readonly statusCode: number,
    public readonly code: string,
  ) {
    super(message);
    this.name = 'AppError';
  }
}

// ✅ Middleware de erro centralizado (Express/Fastify)
app.use((err: Error, req: Request, res: Response, next: NextFunction) => {
  if (err instanceof AppError) {
    return res.status(err.statusCode).json({ error: err.code, message: err.message });
  }
  console.error('Unexpected error:', err);
  return res.status(500).json({ error: 'INTERNAL_ERROR' });
});

// ❌ NUNCA: engolir erros
try { doSomething(); } catch {} // PROIBIDO
```

### Validação de input (fronteira da API)
```typescript
// ✅ Zod para validação + inferência de tipo
import { z } from 'zod';

const CreateUserSchema = z.object({
  name: z.string().min(1).max(255),
  email: z.string().email(),
  age: z.number().int().positive().optional(),
});

type CreateUserInput = z.infer<typeof CreateUserSchema>;

// No handler:
const parsed = CreateUserSchema.safeParse(req.body);
if (!parsed.success) {
  return res.status(400).json({ errors: parsed.error.flatten() });
}
```

### Variáveis de ambiente
```typescript
// ✅ Validar no boot — fail fast
import { z } from 'zod';

const EnvSchema = z.object({
  NODE_ENV: z.enum(['development', 'production', 'test']),
  PORT: z.coerce.number().default(3000),
  DATABASE_URL: z.string().url(),
});

export const env = EnvSchema.parse(process.env);
// Se faltar variável, a app NÃO sobe — erro claro no startup
```

### Testes
```typescript
// ✅ Vitest ou Jest — describe/it com nomes descritivos
describe('UserService', () => {
  describe('create', () => {
    it('should create user with valid data', async () => {
      const user = await service.create({ name: 'Ada', email: 'ada@test.com' });
      expect(user).toMatchObject({ name: 'Ada', email: 'ada@test.com' });
      expect(user.id).toBeDefined();
    });

    it('should throw on duplicate email', async () => {
      await service.create({ name: 'Ada', email: 'ada@test.com' });
      await expect(service.create({ name: 'Ada2', email: 'ada@test.com' }))
        .rejects.toThrow('EMAIL_EXISTS');
    });
  });
});
```

## Workflow de validação

```bash
# Rodar ANTES de qualquer commit/PR
npx tsc --noEmit                    # type-check
npx eslint . --max-warnings=0       # lint (zero warnings)
npx vitest run                      # testes
```

## Pegadinhas comuns

- `any` é vírus — cada `any` é um bug futuro. Use `unknown` + type guard
- `as` (type assertion) esconde erros — prefira narrowing com `if`/`in`
- `package-lock.json` SEMPRE commitado — sem ele, builds não são reproduzíveis
- Node.js ≥18: use `node --import` ao invés de `-r` para ESM loaders
- ESM vs CJS: se `"type": "module"` no package.json, imports precisam de extensão
