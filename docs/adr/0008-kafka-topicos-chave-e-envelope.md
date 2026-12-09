# ADR-0008: Kafka com um tópico por evento, employeeId como chave e envelope próprio

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

O enunciado aceita Spring Events com `@Async`, Spring Cloud Stream, Kafka (preferido) ou RabbitMQ. O autor não tinha experiência prática com nenhum broker. Para os tópicos, as opções eram um por evento ou um único; para a chave de partição, `employeeId` ou nenhuma.

## Decisão

- Kafka, com `spring-kafka`, como mensageria do perfil padrão.
- Tópicos `employee.created` e `employee.status-changed`, com `employeeId` como chave.
- Toda mensagem usa o envelope JSON da seção 7 da spec (`eventId`, `eventType`, `eventVersion`, `occurredAt`, `aggregateId`, `payload`), com `eventId` e `eventType` também nos headers.

## Consequências

- Segue a preferência do enunciado.
- Os eventos de um mesmo colaborador chegam em ordem dentro de cada tópico. Entre os dois tópicos não há garantia de ordem; o histórico guarda `occurredAt` para reconstruir a sequência.
- Tópicos separados permitem que um consumidor futuro assine só o evento que lhe interessa.
- Exige infraestrutura a mais (Compose e Testcontainers) e uma curva de aprendizado. A skill `messaging-adapter` concentra o padrão e o checklist.

## Como testar

Disponível a partir do PR 11.

1. Suba o ambiente com `docker compose up -d` e a aplicação no perfil padrão.
2. Crie um colaborador e leia o tópico `employee.created` com o console consumer do Kafka, exibindo chave e headers (o comando exato fica no README, PR 13). Há uma mensagem com a chave igual ao id do colaborador e o envelope completo.
3. Inative o colaborador e leia `employee.status-changed`. A mensagem traz `previousStatus` `ACTIVE` e `newStatus` `INACTIVE`.
4. Rode `./gradlew integrationTest --tests "*Kafka*"`. Os testes de publicação e consumo passam.
