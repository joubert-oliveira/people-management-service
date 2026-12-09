# Checklist: messaging-adapter

- [ ] Todo `DomainEvent` tem tipo e tópico no `switch` do serializador; o envelope tem `eventId`, `eventType`, `eventVersion`, `occurredAt`, `aggregateId` e `payload` (ADR-0008).
- [ ] Os eventos vão para `outbox_events` na mesma transação do agregado; nada é publicado direto do caso de uso (ADR-0010).
- [ ] O relay lê em ordem de `occurred_at`, espera a confirmação, marca `published_at` e interrompe o lote na primeira falha, registrando `attempts` e `last_error`.
- [ ] A mensagem no Kafka usa o id do agregado como chave e leva `eventId` e `eventType` nos headers.
- [ ] O publicador Kafka tem `@Profile("!standalone")` e o de Spring Events, `@Profile("standalone")` (ADR-0012).
- [ ] Os consumidores ficam em `interfaces.messaging`, só convertem a mensagem e chamam um caso de uso.
- [ ] Todo `@KafkaListener` tem `groupId` explícito.
- [ ] O histórico ignora `eventId` repetido, e a chave primária cobre a corrida (ADR-0011).
- [ ] Nenhum log tem nome, e-mail ou o payload inteiro (ADR-0009).
- [ ] O payload é guardado como texto (ADR-0013).
- [ ] Há testes de publicação, consumo, entrega duplicada, perfil `standalone` e ausência de dados pessoais no log.
- [ ] `scripts/validate.sh` e `./gradlew integrationTest` passam.
