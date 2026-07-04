---
name: react-frontend
description: >
  Desenvolvimento frontend com React e TypeScript: componentes,
  hooks, estado, testes. Invocar para qualquer trabalho com React.
---

# React + TypeScript

## Setup de projeto — checklist

- [ ] Vite como bundler (não CRA — descontinuado)
- [ ] TypeScript strict mode
- [ ] ESLint + Prettier (ou Biome)
- [ ] Path aliases: `@/` → `src/`
- [ ] Estrutura de pastas consistente

## Estrutura de projeto
```
src/
  components/           # Componentes reutilizáveis
    ui/                 # Primitivos (Button, Input, Modal)
    layout/             # Layout (Header, Sidebar, Footer)
  features/             # Feature modules (cada um auto-contido)
    users/
      components/
      hooks/
      api.ts
      types.ts
  hooks/                # Hooks globais reutilizáveis
  lib/                  # Utilitários, clients, config
  types/                # Types globais
  pages/ ou routes/     # Páginas/rotas
```

## Padrões obrigatórios

### Componentes
```tsx
// ✅ Props tipadas, destructuring, sem any
interface UserCardProps {
  user: User;
  onEdit?: (id: string) => void;
}

export function UserCard({ user, onEdit }: UserCardProps) {
  return (
    <div className="user-card">
      <h3>{user.name}</h3>
      {onEdit && <button onClick={() => onEdit(user.id)}>Editar</button>}
    </div>
  );
}

// ❌ NUNCA: React.FC (problemas com generics + children implícito)
// ❌ NUNCA: export default (dificulta refactoring e imports)
```

### Hooks customizados
```tsx
// ✅ Hook encapsula lógica + estado
function useUsers() {
  const [users, setUsers] = useState<User[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<Error | null>(null);

  useEffect(() => {
    fetchUsers()
      .then(setUsers)
      .catch(setError)
      .finally(() => setLoading(false));
  }, []);

  return { users, loading, error };
}
```

### Data fetching (TanStack Query)
```tsx
// ✅ Queries declarativas com cache automático
function useUser(id: string) {
  return useQuery({
    queryKey: ['users', id],
    queryFn: () => api.getUser(id),
    staleTime: 5 * 60 * 1000,
  });
}

function useCreateUser() {
  const queryClient = useQueryClient();
  return useMutation({
    mutationFn: api.createUser,
    onSuccess: () => queryClient.invalidateQueries({ queryKey: ['users'] }),
  });
}
```

### Formulários (React Hook Form + Zod)
```tsx
const schema = z.object({
  name: z.string().min(1, 'Nome obrigatório'),
  email: z.string().email('Email inválido'),
});

type FormData = z.infer<typeof schema>;

function UserForm({ onSubmit }: { onSubmit: (data: FormData) => void }) {
  const { register, handleSubmit, formState: { errors } } = useForm<FormData>({
    resolver: zodResolver(schema),
  });

  return (
    <form onSubmit={handleSubmit(onSubmit)}>
      <input {...register('name')} />
      {errors.name && <span>{errors.name.message}</span>}
      <input {...register('email')} />
      {errors.email && <span>{errors.email.message}</span>}
      <button type="submit">Salvar</button>
    </form>
  );
}
```

### Testes (Vitest + Testing Library)
```tsx
import { render, screen } from '@testing-library/react';
import userEvent from '@testing-library/user-event';

describe('UserCard', () => {
  it('should render user name', () => {
    render(<UserCard user={{ id: '1', name: 'Ada' }} />);
    expect(screen.getByText('Ada')).toBeInTheDocument();
  });

  it('should call onEdit when button clicked', async () => {
    const onEdit = vi.fn();
    render(<UserCard user={{ id: '1', name: 'Ada' }} onEdit={onEdit} />);
    await userEvent.click(screen.getByText('Editar'));
    expect(onEdit).toHaveBeenCalledWith('1');
  });
});
```

## Workflow de validação

```bash
npx tsc --noEmit                  # type-check
npx eslint . --max-warnings=0    # lint
npx vitest run                   # testes
npm run build                    # build de produção (verifica tudo)
```

## Pegadinhas comuns

- `useEffect` com dep array vazia `[]` = roda 1x (não zero, não N vezes)
- `key` em listas: use ID estável, NUNCA index (quebra com reorder/delete)
- `useState` com objeto: spread é shallow — nested objects precisam de deep copy
- React 18+ StrictMode: monta/desmonta 2x em dev — se seu efeito quebra, tem bug
- `useMemo`/`useCallback`: use pra estabilizar referências, não pra "performance"
