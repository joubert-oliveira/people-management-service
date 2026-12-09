# people-management-service

Serviço backend do time de Gente & Gestão para gerenciar colaboradores, departamentos, cargos e eventos assíncronos. É um teste técnico: o software e o kit de skills do agente são avaliados juntos, e aceitar saída do agente sem verificar conta como falha de engenharia.

## Estado atual

PRs 1 a 5 concluídos: fundação, PRD, spec e ADRs, esqueleto com as salvaguardas e configuração do agente. Em andamento: PR 6, o kit de skills v1. Ainda não existem features; a primeira é o Department (PR 7), feita com as skills.

Atualize esta seção a cada PR.

## Fontes de verdade

Em caso de conflito, vale esta ordem:

1. `docs/prd.md`: regras de negócio.
2. `docs/spec.md`: contrato técnico.
3. `docs/adr/`: decisões de arquitetura.

Se algo não estiver nesses documentos, pergunte ao autor em vez de decidir.

## Arquitetura em resumo

Hexagonal, no pacote `io.github.joubertoliveira.peoplemanagement` (spec, seção 2; ADR-0001 a ADR-0004):

- `domain`: agregados, value objects, eventos e portas de saída. Nenhum framework.
- `application`: casos de uso e portas de entrada. Depende só de `domain`; usa Spring só para `@Service` e `@Transactional`; devolve DTOs.
- `infrastructure`: adaptadores de saída (JPA, Outbox, mensageria) e configuração.
- `interfaces`: adaptadores de entrada (REST, consumidores de eventos). Depende só de `application`.

Dentro de cada camada, os pacotes são organizados por tipo (`domain.model`, `domain.exception`, `application.port.in`, `infrastructure.persistence.entity` etc.), conforme a spec, seção 2, e o ADR-0023. As exceções de domínio são traduzidas pela aplicação em `ApplicationException`, e `interfaces` conhece só essa exceção (ADR-0022).

Essas regras são verificadas pelo `ArchitectureTest`. Se uma regra impedir algo que parece necessário, pare e pergunte: a saída é um ADR novo, não contornar o teste.

## Skills

Uma feature nova usa as skills de `.claude/skills/` nesta ordem: `domain-model`, `application-use-case`, `persistence-adapter`, `rest-adapter` e, se a feature emitir eventos, `messaging-adapter`.

Cada skill tem `SKILL.md`, `checklist.md`, `examples.md` e `scripts/validate.sh`. Ao terminar uma skill, rode o script dela (com `--static-only`, ele pula o Gradle) e aplique o checklist antes de passar para a próxima. Os exemplos usam o agregado fictício `Team`, que não existe no projeto: siga o padrão, não copie o nome. O desenho das skills está em `docs/ai-kit/README.md`.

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

## Comandos

| Comando | O que faz |
|---|---|
| `./gradlew test` | Testes unitários e de arquitetura (ArchUnit), sem Docker |
| `./gradlew integrationTest` | Testes de integração com Testcontainers; exige Docker |
| `./gradlew check` | Tudo: unitários, integração, cobertura mínima (JaCoCo) e formatação (Spotless) |
| `./gradlew spotlessApply` | Formata o código no padrão google-java-format |
| `docker compose up -d` e `./gradlew bootRun` | Sobe o PostgreSQL e a aplicação no perfil padrão |
| `./gradlew bootRun --args='--spring.profiles.active=standalone'` | Sobe a aplicação sem container (H2) |

Convenções que afetam as salvaguardas:

- Testes de integração levam `@Tag("integration")`; sem a tag, o teste roda como unitário.
- Classes de configuração ficam em `infrastructure.config`, que não conta para a cobertura.

## Fluxo de trabalho

- A `main` é protegida: toda mudança entra por pull request, com as conversas resolvidas, sem force push. O merge é feito com merge commit, para preservar o histórico.
- Branches seguem `<tipo>/<descricao-em-kebab-case>`, com os tipos do Conventional Commits: `feat`, `fix`, `docs`, `chore`, `refactor`, `test`, `ci`, `build`. Exemplo: `feat/department-creation`.
- Mensagens de commit seguem o Conventional Commits.
- Commit, push e PR são feitos só pelo autor: esses comandos estão proibidos nas permissões. Ao terminar, mostre o que mudou e sugira as mensagens de commit.
- Todo PR atualiza o `AI_USAGE.md` (decisões, intervenções, tempo) e a sua linha no índice de `docs/ai-sessions/README.md`.
- As sessões com o agente não são exportadas. A evidência de uso do agente fica na descrição dos PRs e nos commits, conforme `docs/ai-sessions/README.md`: diga qual skill ou agente produziu cada parte e mantenha as correções feitas à mão em commits separados.

## Antes de encerrar uma tarefa

1. Rode o subagente `code-reviewer` sobre as mudanças e corrija tudo o que ele marcar como **bloqueia**.
2. Ao encerrar, o hook de testes roda `./gradlew test`. Se falhar, corrija; não tente encerrar de novo sem mudar nada.
3. Para mudanças em persistência, mensageria ou configuração, rode também `./gradlew integrationTest`.

O kit completo (permissões, hooks, revisor e política de dados) está documentado em `docs/ai-kit/`.

## Dados e segredos

- Nunca leia, exiba ou copie `.env`, chaves, certificados, credenciais ou variáveis de ambiente. As regras de permissão e o hook `.claude/hooks/block-sensitive-files.sh` bloqueiam essas operações; não tente contorná-los. Se precisar de um valor, peça ao autor.
- Use apenas dados fictícios em testes, exemplos e documentação, com e-mails em `@example.com`. Nada de nome, e-mail, CPF ou outro dado de pessoa real.
- Nunca peça, leia ou reproduza dados ou logs de produção, nem informação interna do banco (nomes de sistemas, endereços de rede, código de outros projetos). A política completa está em `docs/ai-kit/data-policy.md`.

## Idioma

Documentação em português. Código, pacotes, tabelas e rotas em inglês, seguindo os nomes do enunciado (`Employee`, `Department`, `Position`).
