# ADR-0020: Branches semânticas, Conventional Commits e merge commit

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

O histórico de commits e PRs é evidência exigida pelo enunciado, e as sessões com o agente não são exportadas (AI_USAGE, D3). O histórico precisa mostrar o que o agente entregou e o que foi ajustado à mão.

## Decisão

- Branches no formato `<tipo>/<descricao-em-kebab-case>`, com os tipos do Conventional Commits.
- Mensagens de commit no padrão Conventional Commits.
- Um PR por fase do plano, integrado à `main` com merge commit, que preserva os commits do PR.
- Correções feitas à mão sobre a saída do agente em commits separados; cada PR atualiza o índice de `docs/ai-sessions/README.md`.

## Consequências

- O histórico conta a história do trabalho, PR a PR.
- O histórico fica mais longo que com squash.

## Como testar

Disponível a partir do PR 1.

1. `git log --merges --oneline main` mostra um merge para cada PR.
2. `git log --format=%s main | grep -vE "^(Merge|Initial commit|feat|fix|docs|chore|refactor|test|ci|build)"` não devolve nada.
3. No ruleset da `main`, o único método de merge permitido é merge commit (configurado no PR 4).
