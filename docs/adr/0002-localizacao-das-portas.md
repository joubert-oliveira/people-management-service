# ADR-0002: Portas de saída no domínio, portas de entrada na aplicação

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

Na arquitetura hexagonal, as portas podem ficar no domínio ou na aplicação. A checagem de unicidade é um serviço de domínio (ADR-0007) e precisa consultar dados. Como o domínio não pode depender da aplicação, pelo menos essa porta tem de ficar no domínio. As opções eram colocar todas as portas de saída no domínio, ou só a de unicidade.

## Decisão

- Portas de saída em `domain.port`: `DepartmentRepository`, `PositionRepository`, `EmployeeRepository` e `DomainEventOutbox`.
- Portas de entrada em `application.port.in`, uma interface por caso de uso.
- Adaptadores que implementam as portas de saída ficam em `infrastructure`.

## Consequências

- Os contratos de persistência ficam num só lugar, usados pelo domínio e pela aplicação.
- As portas do domínio não podem expor tipos do Spring Data. A paginação usa tipos próprios (ADR-0016).

## Como testar

Disponível a partir do PR 7.

1. Abra `domain/port` e confira que só há interfaces, sem nenhum import de `org.springframework`.
2. Rode `./gradlew test --tests "*ArchitectureTest*"`. A regra que proíbe framework no domínio cobre também as portas.
3. Confira que cada interface de `domain.port` tem uma implementação em `infrastructure`: `grep -rl "implements .*Repository\|implements DomainEventOutbox" src/main/java`.
