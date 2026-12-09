# ADR-0013: PostgreSQL como padrão, Flyway e JSON guardado como texto

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

JPA é obrigatório; o enunciado prefere PostgreSQL e aceita H2; as migrations podem ser Flyway ou Liquibase. O payload em JSON vai para o Outbox e para o histórico, e as migrations precisam rodar tanto no PostgreSQL quanto no H2 do perfil `standalone`. Para a coluna JSON, as opções eram texto nos dois bancos, `jsonb` no PostgreSQL com migrations separadas por banco, ou JSON com o H2 em modo PostgreSQL.

## Decisão

- PostgreSQL no perfil padrão; H2 em memória no perfil `standalone`.
- Flyway, com uma única sequência de migrations em `src/main/resources/db/migration` para os dois bancos.
- Só tipos comuns aos dois bancos: `uuid`, `timestamp with time zone`, `varchar` e `text`. JSON é guardado como texto.
- A unicidade que ignora maiúsculas usa uma coluna normalizada (`normalized_name`), que funciona igual nos dois bancos.

## Consequências

- Cada mudança de schema é uma migration só.
- Sem `jsonb`, consultar dentro do JSON é menos eficiente. Nenhuma regra atual precisa disso.
- O SQL fica restrito ao que os dois bancos têm em comum, e as migrations são exercitadas nos dois (Testcontainers e teste do perfil `standalone`).

## Como testar

Disponível a partir do PR 4.

1. Rode `./gradlew integrationTest`. O Flyway aplica todas as migrations no PostgreSQL do Testcontainers sem erro.
2. Rode o teste do perfil `standalone`. As mesmas migrations são aplicadas no H2.
3. Com `docker compose up -d` e a aplicação rodando, consulte `flyway_schema_history` no PostgreSQL. Todas as versões aparecem com `success` verdadeiro.
