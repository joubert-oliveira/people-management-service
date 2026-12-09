# people-management-service

Serviço backend do time de Gente & Gestão para gerenciar colaboradores, departamentos, cargos e eventos assíncronos. É um teste técnico: o software e o kit de skills do agente são avaliados juntos, e aceitar saída do agente sem verificar conta como falha de engenharia.

## Estado atual

PRs 1 (fundação) e 2 (PRD) concluídos. Em andamento: PR 3, com a spec em `docs/spec.md` e os ADRs em `docs/adr/`. Ainda não existem código nem skills. Não escreva código de produção antes do esqueleto (PR 4) e do kit de skills (PR 6).

Atualize esta seção a cada PR.

## Fontes de verdade

Em caso de conflito, vale esta ordem:

1. `docs/prd.md`: regras de negócio.
2. `docs/spec.md`: contrato técnico.
3. `docs/adr/`: decisões de arquitetura.

Se algo não estiver nesses documentos, pergunte ao autor em vez de decidir.

## Ordem de trabalho

Cada fase é um PR:

1. Fundação do repositório
2. PRD
3. Spec e ADRs
4. Esqueleto e salvaguardas (ArchUnit, JaCoCo, Spotless, CI)
5. Configuração do agente (hooks, subagente revisor, permissões finais)
6. Kit de skills v1
7. Department com as skills
8. Kit de skills v2
9. Position com as skills
10. Employee
11. Mensageria (Kafka e Outbox)
12. Operação (Actuator e logs estruturados)
13. Fechamento (README, diagrama, AI_USAGE)

## Fluxo de trabalho

- A `main` é protegida: toda mudança entra por pull request, com as conversas resolvidas, sem force push. O merge é feito com merge commit, para preservar o histórico.
- Branches seguem `<tipo>/<descricao-em-kebab-case>`, com os tipos do Conventional Commits: `feat`, `fix`, `docs`, `chore`, `refactor`, `test`, `ci`, `build`. Exemplo: `feat/department-creation`.
- Mensagens de commit seguem o Conventional Commits.
- Nunca faça commit, push ou abra PR sem aprovação explícita do autor no chat. Mostre o que mudou e espere.
- Todo PR atualiza o `AI_USAGE.md` (decisões, intervenções, tempo) e a sua linha no índice de `docs/ai-sessions/README.md`.
- As sessões com o agente não são exportadas. A evidência de uso do agente fica na descrição dos PRs e nos commits, conforme `docs/ai-sessions/README.md`: diga qual skill ou agente produziu cada parte e mantenha as correções feitas à mão em commits separados.

## Dados e segredos

- Nunca leia, exiba ou copie `.env`, chaves, certificados, credenciais ou variáveis de ambiente. As regras de permissão e o hook `.claude/hooks/block-sensitive-files.sh` bloqueiam essas operações; não tente contorná-los. Se precisar de um valor, peça ao autor.
- Use apenas dados fictícios em testes, exemplos e documentação. Nada de nome, e-mail, CPF ou outro dado de pessoa real.

## Idioma

Documentação em português. Código, pacotes, tabelas e rotas em inglês, seguindo os nomes do enunciado (`Employee`, `Department`, `Position`).
