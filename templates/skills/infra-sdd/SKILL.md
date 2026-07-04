---
name: infra-sdd
description: >
  Spec-Driven Development aplicado a infraestrutura (IaC/Terraform, K8s,
  pipelines). Como escrever specs e planos para mudanças de infra, com
  acceptance criteria verificáveis e rollback. Invocar em trabalho de infra.
---

# SDD para Infraestrutura

Infra é código — e código de infra também nasce de uma spec. A diferença é
que os acceptance criteria são sobre **estado de recursos** e **segurança**,
e o `plan.md` precisa tratar `plan/apply`, rollback e blast radius com rigor.

## Acceptance criteria de infra — exemplos

```
AC-1 — Dado o módulo aplicado em homologação, quando rodo `terraform plan`,
       então não há drift (0 to add, 0 to change, 0 to destroy).

AC-2 — Dado o bucket S3 criado, quando inspeciono via AWS API,
       então versionamento está habilitado e acesso público bloqueado.

AC-3 — Dado o Deployment aplicado, quando consulto o cluster,
       então há 3 réplicas Ready e o Service aponta para a porta correta.
```

> Acceptance criteria de infra são **verificáveis por comando** (terraform
> plan, aws ... describe, kubectl get). Cite o comando no critério quando útil.

## O plan.md de infra precisa cobrir

- **Estratégia de apply**: `plan` revisado antes de `apply`; nunca `apply` direto.
- **Rollback**: como reverter (`terraform apply` do estado anterior, revert do
  manifesto via GitOps, etc.).
- **Blast radius**: quais recursos/serviços são afetados se algo falhar.
- **Segurança**: least privilege, secrets fora do código, encryption at rest/in transit.
- **Custo**: estimativa de impacto financeiro da mudança.

## Validação (rode antes de qualquer apply)

```bash
# Terraform
terraform fmt -check -recursive
terraform validate
tflint
checkov -d .
terraform plan -out=tfplan -detailed-exitcode

# Kubernetes
kube-linter lint manifests/
kubectl diff -f manifests/

# Docker
hadolint Dockerfile
```

## Regras invioláveis (alinhadas a GitOps)

- Mudanças em workloads K8s vão via **commit** nos repos de manifests —
  PROIBIDO `kubectl apply`/`patch` direto em produção.
- IaC: state remoto, providers com versão pinada (`~> X.Y`), nunca `:latest` em imagens.
- Secrets só em cofre (Key Vault / Variable Groups), nunca hardcoded.
- O `@developer` tem `terraform apply` e `kubectl apply` como **ask** e
  `destroy`/`delete` como **deny** — respeite os gates.

## Rastreabilidade

- Arquivos `.tf` e manifestos novos carregam `# Spec: docs/specs/NNNN-...` no topo.
- Commit: `feat(infra): msg [spec: NNNN]`.

## Checklist pré-PR de infra

- [ ] `terraform plan` limpo (sem mudança inesperada) ou diff revisado
- [ ] Validadores verdes (fmt, validate, tflint, checkov / kube-linter)
- [ ] Rollback documentado no plan.md
- [ ] Sem secrets no código; least privilege aplicado
- [ ] Cada acceptance criterion verificável por comando
