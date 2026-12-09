---
name: persistence-adapter
description: Cria ou altera a persistência de um agregado (migration Flyway, entidade JPA, repositório Spring Data, mapper manual e adaptador que implementa a porta do domínio), com testes de ida e volta e de integração com PostgreSQL. Use depois de domain-model e application-use-case.
allowed-tools: Bash("${CLAUDE_SKILL_DIR}/scripts/validate.sh" *)
---

# persistence-adapter

Implementa a porta de saída que a `domain-model` definiu. A migration fica nesta skill porque ela só faz sentido junto da entidade que a usa.

## Antes de começar

1. Leia a tabela do agregado na seção 8 do `docs/spec.md` e as premissas de tamanho (PT-01).
2. Leia os ADRs: 0004 (JPA separado, mapper manual), 0007 (unicidade), 0013 (banco, migrations, JSON em texto), 0022 (tradução de constraint), 0023 (pacotes).
3. Veja o padrão em [examples.md](examples.md), com o agregado fictício `Team`.

## Onde cada arquivo fica

| Tipo | Local | Nome |
|---|---|---|
| Migration | `src/main/resources/db/migration` | `V<n>__<descricao_em_snake_case>.sql` |
| Entidade JPA | `infrastructure.persistence.entity` | `XxxJpaEntity` |
| Repositório Spring Data | `infrastructure.persistence.repository` | `XxxJpaRepository` |
| Mapper | `infrastructure.persistence.mapper` | `XxxMapper` |
| Adaptador da porta | `infrastructure.persistence.adapter` | `XxxPersistenceAdapter` |
| Beans de serviços de domínio e `Clock` | `infrastructure.config` | `DomainServicesConfig` |

## Passos

1. **Migration.** Próximo número livre de `V<n>`. SQL que roda igual no PostgreSQL e no H2:
   - tipos `uuid`, `varchar(n)`, `text`, `timestamp with time zone`, `boolean`, `integer`;
   - JSON em `text`, nunca `jsonb`; nada de `serial`, `::`, `on conflict`;
   - constraints com nome: `uk_<tabela>_<coluna>`, `fk_<tabela>_<referencia>`, `ck_<tabela>_<coluna>`, e índices `ix_<tabela>_<colunas>`;
   - unicidade que ignora maiúsculas por uma coluna normalizada com `unique`, não por índice sobre `lower(...)`.
   Uma migration aplicada nunca é editada: corrija com uma nova.
2. **Entidade JPA.** `@Entity` com `@Table` e `@Column` explícitos, construtor `protected` sem argumentos para o JPA e um construtor completo. Os tipos espelham a migration: `UUID`, `String`, `Instant`. Nada de `@ManyToOne` ou `@OneToMany` entre agregados: referências são por id (ADR-0004).
3. **Repositório Spring Data.** Interface que estende `JpaRepository<XxxJpaEntity, UUID>`, com só as consultas que a porta precisa.
4. **Mapper.** Classe `final` com métodos estáticos `toEntity(Agregado)` e `toDomain(XxxJpaEntity)`. O `toDomain` usa a fábrica `restore` do agregado, que não registra eventos. Mapeie **todos** os campos.
5. **Adaptador.** `@Component` que implementa a porta do domínio:
   - grave com `saveAndFlush`, para que uma violação de constraint apareça dentro da transação do caso de uso;
   - capture `DataIntegrityViolationException`, identifique a constraint pelo nome e lance a exceção de domínio correspondente; se não reconhecer, relance;
   - converta `PageQuery` em `PageRequest` com a ordenação da spec (nome e depois id) e devolva `PageResult`.
6. **Beans.** Declare em `DomainServicesConfig` cada serviço de domínio novo e, uma vez, o `Clock` (`Clock.systemUTC()`).
7. **Testes:**
   - unitário do mapper: ida e volta devolve um agregado com todos os campos iguais;
   - integração do adaptador com `@Tag("integration")`, `@SpringBootTest` e `@Import(TestcontainersConfiguration.class)`: salvar e buscar, cada consulta da porta e a tradução de cada constraint única.

   O `StandaloneProfileIntegrationTest` já confere que as migrations também rodam no H2.

## Validação

1. Rode `"${CLAUDE_SKILL_DIR}/scripts/validate.sh"` (ou com `--static-only` para pular o Gradle).
2. Rode `./gradlew integrationTest`.
3. Percorra o [checklist.md](checklist.md).
4. Siga para a skill `rest-adapter`.
