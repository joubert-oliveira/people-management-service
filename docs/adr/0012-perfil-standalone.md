# ADR-0012: Perfil standalone com H2 e Spring Events, mantendo o Outbox

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

O enunciado exige que o serviço rode com e sem container, mas Kafka e PostgreSQL rodam em container. As opções eram trocar o Kafka por Spring Events, usar um Kafka embutido ou exigir Kafka instalado. Também era preciso decidir se, sem container, o Outbox continua no fluxo.

## Decisão

- Perfil `standalone`: H2 em memória no lugar do PostgreSQL e um adaptador de `EventPublisher` sobre o `ApplicationEventPublisher` do Spring.
- O Outbox e o relay funcionam igual. Os consumidores, nesse perfil, são `@EventListener` assíncronos que chamam os mesmos casos de uso dos consumidores Kafka.

## Consequências

- Roda só com o JDK, sem Docker.
- Os casos de uso e o Outbox percorrem o mesmo caminho de código nos dois perfis.
- Esse perfil não exercita o Kafka; a garantia do Kafka vem dos testes com Testcontainers.
- Os dados somem quando a aplicação para.

## Como testar

Disponível a partir do PR 11.

1. Com o Docker desligado, rode `./gradlew bootRun --args='--spring.profiles.active=standalone'`. A aplicação sobe.
2. Crie um departamento, um cargo e um colaborador, e inative o colaborador. As respostas são 201 e 204.
3. No log aparecem duas linhas do consumidor de log, uma para cada evento, só com ids, tipo e status.
4. Rode `./gradlew integrationTest --tests "*StandaloneProfile*"`. O teste confere as duas linhas em `employee_events`.
