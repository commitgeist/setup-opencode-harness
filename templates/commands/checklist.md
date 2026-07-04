---
description: Gerar um checklist de qualidade da spec ("unit tests for English")
---

Você vai gerar um checklist que testa a QUALIDADE DA SPEC em si — não o código.
Pense nele como "testes unitários para o texto da spec": cada item é uma
afirmação que deve ser verdadeira para a spec estar pronta para planejar.

1. Pergunte qual spec (NNNN) e qual o FOCO do checklist, se não informado.
   Focos comuns: `requisitos`, `segurança`, `ux`, `dados`, `operação`.
2. Leia `docs/specs/NNNN-slug/spec.md`.
3. Gere um checklist específico para o foco. Cada item:
   - É uma afirmação verificável sobre a spec (não sobre o código).
   - Tem como resposta SIM/NÃO/N/A com evidência.
   - Foca em completude, clareza, consistência e testabilidade.
4. Salve em `docs/specs/NNNN-slug/checklist-<foco>.md`.

EXEMPLOS de itens (foco requisitos):
- [ ] Todo AC é observável e testável (sem termos vagos como "rápido")?
- [ ] Casos de erro e estados vazios estão especificados?
- [ ] O escopo NÃO-incluído está explícito?
- [ ] Cada requisito funcional mapeia para ao menos um AC?

EXEMPLOS (foco segurança):
- [ ] Inputs e suas validações estão especificados?
- [ ] AuthN/AuthZ estão definidos para cada operação?
- [ ] Dados sensíveis e seu tratamento (log, storage) estão cobertos?

REGRAS:
- O checklist testa o TEXTO da spec, não a implementação.
- Itens devem ser objetivos — se você não consegue responder SIM/NÃO, reescreva.
- Marque o que falha e sugira o command para corrigir (/clarify).
