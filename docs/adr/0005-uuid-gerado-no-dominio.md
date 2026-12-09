# ADR-0005: Identificadores UUID gerados no domínio

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

As opções eram UUID gerado no domínio, UUID gerado no banco ou sequência numérica. O evento de criação do colaborador precisa carregar o id antes de qualquer acesso ao banco.

## Decisão

- Cada agregado gera o próprio id com `UUID.randomUUID()` na criação, encapsulado em value objects (`EmployeeId`, `DepartmentId`, `PositionId`).
- O `eventId` dos eventos de domínio também é um UUID gerado no domínio.

## Consequências

- O evento de criação nasce com o id do colaborador.
- Ids não sequenciais não revelam quantos registros existem.
- UUID aleatório fragmenta mais o índice que uma sequência. É aceitável no volume deste serviço; UUID v7, que é ordenável, fica como evolução.

## Como testar

Disponível a partir do PR 7.

1. Rode `./gradlew test --tests "*EmployeeTest*"`. O teste que cria um colaborador confere que o id não é nulo e que o `EmployeeCreatedEvent` carrega o mesmo id.
2. Com a aplicação rodando, crie dois colaboradores por `POST /api/v1/employees`. Os dois ids são UUIDs diferentes.
