# Checklist: persistence-adapter

- [ ] A migration tem o próximo número livre e o nome `V<n>__<descricao_em_snake_case>.sql`; nenhuma migration já aplicada foi editada.
- [ ] O SQL só usa tipos comuns ao PostgreSQL e ao H2; JSON em `text` (ADR-0013).
- [ ] Constraints e índices têm nome no padrão `uk_`, `fk_`, `ck_`, `ix_`.
- [ ] Os tamanhos das colunas batem com a spec (PT-01) e com as validações dos value objects.
- [ ] A unicidade que ignora maiúsculas usa uma coluna normalizada com `unique`.
- [ ] A entidade JPA está em `infrastructure.persistence.entity`, com `@Table` e `@Column` explícitos e construtor `protected` sem argumentos.
- [ ] Não há relacionamento JPA entre agregados; as referências são por id (ADR-0004).
- [ ] O mapper mapeia todos os campos e usa a fábrica `restore` do agregado.
- [ ] O adaptador grava com `saveAndFlush` e traduz cada constraint única na exceção de domínio correspondente (ADR-0022).
- [ ] A paginação usa a ordenação da spec (nome e depois id) e devolve `PageResult` (ADR-0016).
- [ ] Os serviços de domínio novos e o `Clock` estão declarados em `infrastructure.config`.
- [ ] Há teste de ida e volta para cada mapper e teste de integração do adaptador com `@Tag("integration")`.
- [ ] `ddl-auto` continua `validate`; quem cria o schema é o Flyway.
- [ ] `scripts/validate.sh` e `./gradlew integrationTest` passam.
