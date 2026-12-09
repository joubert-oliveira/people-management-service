# ADR-0006: Eventos de domínio registrados pelo agregado

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

Os eventos podiam ser criados pelo próprio agregado ou pelo caso de uso. A regra "só há evento quando o status de fato muda" (PRD RN-16) depende do estado do colaborador.

## Decisão

- `Employee` mantém uma lista de eventos. `create` registra um `EmployeeCreatedEvent`; `inactivate` registra um `EmployeeStatusChangedEvent` só quando o status muda.
- O caso de uso chama `pullDomainEvents()` depois de operar e entrega os eventos ao `DomainEventOutbox`, na mesma transação.

## Consequências

- A regra que decide se há evento fica junto da regra que muda o status, no domínio, e é testada sem Spring.
- O caso de uso precisa lembrar de drenar os eventos. A skill `application-use-case` cobra isso no checklist, e um teste de integração confere o Outbox.

## Como testar

Disponível a partir do PR 10.

1. Rode `./gradlew test --tests "*EmployeeTest*"` e confira três casos: criar registra um `EmployeeCreatedEvent`; inativar um colaborador ativo registra um `EmployeeStatusChangedEvent` de `ACTIVE` para `INACTIVE`; inativar um colaborador inativo não registra nada (CA-18).
2. Com a aplicação rodando, crie um colaborador e chame `DELETE /api/v1/employees/{id}`. Na tabela `outbox_events` há uma linha `EmployeeCreated` e uma `EmployeeStatusChanged` para esse id.
3. Chame o mesmo `DELETE` de novo. A resposta é 204 e não aparece nenhuma linha nova em `outbox_events`.
