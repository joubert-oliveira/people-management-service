# ADR-0004: Entidades JPA separadas do domínio, com mapper manual

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

JPA é obrigatório e o domínio não pode depender de framework, então o domínio não pode ter `@Entity`. As opções eram entidades JPA com mapper escrito à mão, entidades JPA com MapStruct, ou mapear as classes de domínio por `orm.xml`.

## Decisão

- Entidades JPA em `infrastructure.persistence`, uma por tabela, convertidas de e para o domínio por mappers escritos à mão.
- Os agregados se referenciam por id. Não há `@ManyToOne` entre entidades de agregados diferentes; as chaves estrangeiras existem só no banco.

## Consequências

- O domínio fica livre de anotações, e o mapeamento é explícito e fácil de depurar, sem processador de anotações.
- O código de mapeamento é repetitivo e um campo esquecido passa despercebido. Por isso, cada mapper tem um teste de ida e volta, e a skill `persistence-adapter` cobra isso no checklist.

## Como testar

Disponível a partir do PR 7.

1. Rode `./gradlew test --tests "*ArchitectureTest*"`. A regra de que nenhuma classe de `domain` tem `@Entity` passa.
2. Rode `./gradlew integrationTest --tests "*PersistenceAdapterTest*"`. Salvar e ler de volta cada agregado devolve um objeto igual ao original.
3. Procure relacionamentos entre agregados: `grep -rn "@ManyToOne\|@OneToMany" src/main/java`. Não há resultados.
