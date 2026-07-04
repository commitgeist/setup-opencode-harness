---
name: nextjs-fullstack
description: >
  Desenvolvimento fullstack com Next.js (App Router): páginas, API
  routes, Server Components, Server Actions. Invocar para qualquer
  trabalho com Next.js.
---

# Next.js (App Router)

## Setup — checklist

- [ ] Next.js 14+ com App Router (`app/` directory)
- [ ] TypeScript strict mode
- [ ] Tailwind CSS (ou CSS Modules — nunca CSS global solto)
- [ ] `next.config.ts` (não `.js`) com configuração tipada

## Estrutura
```
app/
  layout.tsx             # Root layout (obrigatório)
  page.tsx               # Home
  (auth)/                # Route group (sem afetar URL)
    login/page.tsx
    register/page.tsx
  users/
    page.tsx             # /users (lista)
    [id]/page.tsx        # /users/:id (detalhe)
  api/                   # Route Handlers (API)
    users/route.ts
src/
  components/
  lib/
  services/
  types/
```

## Padrões obrigatórios

### Server vs Client Component
```tsx
// ✅ Server Component (default) — sem "use client"
// Acessa DB, faz fetch, sem estado/efeitos
async function UsersPage() {
  const users = await db.user.findMany();  // direto no componente!
  return <UserList users={users} />;
}

// ✅ Client Component — precisa de interatividade
'use client';
function SearchInput({ onSearch }: { onSearch: (q: string) => void }) {
  const [query, setQuery] = useState('');
  return <input value={query} onChange={e => setQuery(e.target.value)} />;
}
```

Regra: **Server por padrão. Client SOMENTE para interatividade**
(useState, useEffect, event handlers, browser APIs).

### Route Handlers (API)
```typescript
// app/api/users/route.ts
import { NextRequest, NextResponse } from 'next/server';

export async function GET(request: NextRequest) {
  const users = await userService.findAll();
  return NextResponse.json(users);
}

export async function POST(request: NextRequest) {
  const body = await request.json();
  const parsed = CreateUserSchema.safeParse(body);
  if (!parsed.success) {
    return NextResponse.json(
      { errors: parsed.error.flatten() },
      { status: 400 },
    );
  }
  const user = await userService.create(parsed.data);
  return NextResponse.json(user, { status: 201 });
}
```

### Server Actions
```tsx
// ✅ Server Action para mutations
async function createUser(formData: FormData) {
  'use server';
  const name = formData.get('name') as string;
  const email = formData.get('email') as string;
  // SEMPRE valide no servidor — form data é untrusted
  const parsed = CreateUserSchema.safeParse({ name, email });
  if (!parsed.success) throw new Error('Validation failed');
  await db.user.create({ data: parsed.data });
  revalidatePath('/users');
}
```

### Loading e Error states
```tsx
// app/users/loading.tsx — mostrado automaticamente durante fetch
export default function Loading() {
  return <Skeleton />;
}

// app/users/error.tsx — Error boundary automático
'use client';
export default function Error({ error, reset }: { error: Error; reset: () => void }) {
  return (
    <div>
      <h2>Algo deu errado</h2>
      <button onClick={reset}>Tentar novamente</button>
    </div>
  );
}
```

## Workflow de validação

```bash
npx tsc --noEmit                  # type-check
npx next lint                     # lint (ESLint config do Next)
npx vitest run                    # testes unitários
npm run build                     # build completo (pega erros de SSR)
```

## Pegadinhas comuns

- Server Component NÃO pode usar hooks (`useState`, `useEffect`, etc.)
- Client Component NÃO pode fazer `await` direto — use `useEffect` ou TanStack Query
- `fetch()` em Server Component cacheia por padrão — use `{ cache: 'no-store' }` se precisa de dados frescos
- `revalidatePath` / `revalidateTag` para invalidar cache após mutation
- `"use client"` contamina: se um componente é client, TODOS os children são client
- Metadados (`metadata` export) só funcionam em Server Components
- `next/image`: sempre declare `width`/`height` ou use `fill` — sem dimensões = layout shift
