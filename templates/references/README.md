# References — Código de Referência

> Este diretório contém **arquivos reais** do seu ambiente, usados como
> "fonte da verdade" pelos agentes ao criar novos componentes.

## Como usar

1. **Cole aqui** um arquivo real que funciona no seu projeto
2. O agente **lê este diretório** antes de criar novos arquivos
3. Ele **copia a estrutura, padrões e convenções** e adapta ao novo contexto

## Estrutura esperada

```
references/
├── specs/              ← uma spec/plan/tasks "exemplar" já implementada
├── api/                ← endpoint/controller de referência (perfil dev)
├── tests/              ← exemplo de teste bem escrito
├── infra/              ← módulo Terraform / manifesto K8s real (perfil infra)
├── docker/             ← Dockerfile e docker-compose reais
├── frontend/           ← componente de referência
├── ci/                 ← workflow de CI/CD real
└── README.md           ← este arquivo
```

## Regras para o agente

- **SE** existe um reference para o tipo de arquivo que vai criar → **USE como base**
- **SE** o reference estiver vazio (só .gitkeep) → use o template da skill
- **NUNCA** invente padrões quando existe um reference disponível
- **NUNCA** mude a estrutura do reference sem aprovação explícita do humano

## Dica especial para SDD

Cole em `specs/` uma feature já entregue (spec.md + plan.md + tasks.md) que
represente o "padrão ouro" do time. Os agentes vão imitar o nível de detalhe,
o estilo de acceptance criteria e a granularidade das tasks.

## O que NÃO colocar aqui

- Secrets, tokens, senhas (mesmo de dev)
- Arquivos enormes sem curadoria (crie uma versão enxuta)
- Código deprecated que não representa o padrão atual
