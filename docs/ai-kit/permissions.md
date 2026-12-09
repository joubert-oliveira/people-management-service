# Permissões do agente

As permissões estão em `.claude/settings.json`, versionado. O Claude Code as aplica de verdade, independentemente do que o modelo decidir: uma regra de `deny` não é contornada por instrução no prompt.

## O que o agente faz sem pedir

| Ação | Por quê |
|---|---|
| Ler e buscar arquivos do projeto, exceto os de segredo | É o trabalho básico; os segredos são bloqueados à parte |
| `./gradlew test`, `spotlessApply`, `check`, `integrationTest` e `bootRun` | Verificar o próprio trabalho é obrigação do agente, não exceção |
| `docker compose` | Subir e derrubar o ambiente local para testar |
| Comandos de leitura do Git (`git status`, `git diff`, `git log`) | Ver o que mudou; liberados por padrão no Claude Code |
| Buscar páginas de documentação técnica (Spring, Gradle, Java, Testcontainers, ArchUnit, springdoc, Kafka, Flyway, Hibernate, GitHub, Claude Code) | Consultar a documentação oficial evita que o agente invente APIs |

## O que o agente pede antes de fazer

| Ação | Por quê |
|---|---|
| Editar ou criar arquivos | Comportamento padrão do Claude Code; a pessoa vê cada mudança |
| Qualquer outro comando de terminal | Comportamento padrão; o que não está na lista acima precisa de aprovação |
| Buscar na web ou abrir páginas fora da lista de documentação | O conteúdo da internet é imprevisível |

## O que o agente nunca faz

| Ação | Por quê |
|---|---|
| `git commit`, `git push`, `gh pr create`, `gh pr merge` | Commit, push e PR são da pessoa: é a revisão humana antes de qualquer coisa entrar no histórico (AI_USAGE, D40) |
| `git reset --hard` | Apaga trabalho sem volta |
| Ler `.env`, chaves, certificados e `secrets/` | Política de dados ([data-policy.md](data-policy.md)) |

## Hooks

| Momento | Hook | Efeito |
|---|---|---|
| Antes de cada ação | `block-sensitive-files.sh` | Bloqueia acesso a segredos e a variáveis de ambiente |
| Depois de cada edição | `format-java.sh` | Formata o arquivo Java editado |
| Ao encerrar a tarefa | `run-unit-tests.sh` | Roda `./gradlew test` se houve mudança no código; se falhar, impede o encerramento |

## Como mudar

- Para o time todo: editar `.claude/settings.json` num PR e registrar a decisão no `AI_USAGE.md`.
- Só para você: `.claude/settings.local.json`, que não é versionado e não desfaz as regras de `deny` do projeto.
