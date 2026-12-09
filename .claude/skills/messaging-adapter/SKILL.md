---
name: messaging-adapter
description: Cria ou altera o fluxo de eventos de domínio (gravação no Outbox, envelope JSON, relay por polling, publicação no Kafka ou em Spring Events no perfil standalone, consumidores idempotentes de log e de histórico), com testes de publicação, consumo e entrega duplicada. Use quando uma feature emite ou consome eventos.
allowed-tools: Bash("${CLAUDE_SKILL_DIR}/scripts/validate.sh" *)
---

# messaging-adapter

Leva os eventos que a `domain-model` registra e que a `application-use-case` entrega ao `DomainEventOutbox` até os consumidores. É a parte do projeto com menos experiência prática do autor (AI_USAGE, D19): siga os passos e o checklist à risca e não invente atalhos.

## Antes de começar

1. Leia a seção 7 do `docs/spec.md` (envelope, tópicos, Outbox, consumidores, perfil `standalone`) e as regras RN-15 a RN-17 do PRD.
2. Leia os ADRs: 0008 (Kafka, tópicos, chave, envelope), 0009 (dados pessoais em eventos e logs), 0010 (Outbox), 0011 (consumidores idempotentes), 0012 (perfil `standalone`), 0013 (JSON em texto).
3. Veja o padrão em [examples.md](examples.md), com os eventos do agregado fictício `Team`.

## Onde cada arquivo fica

| Tipo | Pacote |
|---|---|
| Adaptador do `DomainEventOutbox`, serializador do envelope, relay, publicadores | `infrastructure.messaging` |
| Entidade e repositório do Outbox e do histórico | `infrastructure.persistence.entity` e `.repository` |
| Tópicos, agendamento e execução assíncrona | `infrastructure.config` |
| Envelope recebido pelos casos de uso e mensagem do Spring Events | `application.dto` (`EventEnvelope`, `PublishedEvent`) |
| Casos de uso de log e de histórico | `application.port.in` e `application.service` |
| Consumidores (Kafka e Spring Events) | `interfaces.messaging` |

## Passos

1. **Envelope e mapeamento.** O serializador converte cada `DomainEvent` em envelope JSON (spec, seção 7). Tipo e tópico vêm de um `switch` sobre a interface selada `DomainEvent`: um evento novo sem caso não compila.
2. **Gravação no Outbox.** O adaptador do `DomainEventOutbox` grava uma linha em `outbox_events` por evento, na transação do caso de uso, com o envelope em `payload` (texto) e `published_at` nulo. A migration da tabela segue a skill `persistence-adapter`.
3. **Relay.** Classe com `@Scheduled(fixedDelayString = "${app.outbox.poll-interval:1000}")`:
   - lê até `app.outbox.batch-size` eventos pendentes, em ordem de `occurred_at`;
   - publica cada um pela interface `EventPublisher` e espera a confirmação;
   - com sucesso, preenche `published_at`; com falha, incrementa `attempts`, guarda `last_error` e **interrompe o lote**.
4. **Publicadores.** Duas implementações de `EventPublisher`:
   - Kafka, com `@Profile("!standalone")`: `KafkaTemplate<String, String>`, chave = `aggregateId`, headers `eventId` e `eventType`, e `.get(...)` com timeout para esperar a confirmação;
   - Spring Events, com `@Profile("standalone")`: publica o mesmo JSON, dentro de um `PublishedEvent` (em `application.dto`, porque o consumidor em `interfaces` só pode depender de `application`), pelo `ApplicationEventPublisher`.
5. **Consumidores** em `interfaces.messaging`, um por responsabilidade, assinando todos os tópicos:
   - Kafka, com `@Profile("!standalone")` e `@KafkaListener` com `groupId` explícito (`people-management-service.employee-log` ou `.employee-history`);
   - Spring Events, com `@Profile("standalone")`, `@Async` e `@EventListener`.
   Os dois chamam o mesmo caso de uso. O consumidor só converte a mensagem em `EventEnvelope`; a regra fica na aplicação.
6. **Casos de uso.**
   - Histórico: se o `eventId` já está gravado, não faz nada; senão, grava. A chave primária `event_id` cobre a corrida entre duas entregas.
   - Log: registra só `eventId`, `eventType`, o id do agregado e os status. **Nunca** nome, e-mail ou o payload inteiro (ADR-0009).
7. **Testes:**
   - unitários: serializador (envelope com os campos da spec), casos de uso de log e de histórico (incluindo evento repetido);
   - integração com `@Tag("integration")` e Testcontainers Kafka: publicação no tópico certo com a chave certa, consumo até o histórico e o mesmo envelope entregue duas vezes gravado uma vez (CA-20, CA-21);
   - integração do perfil `standalone`: o mesmo fluxo sem Kafka;
   - um teste que captura o log do consumidor e confere que não há nome nem e-mail.

## Validação

1. Rode `"${CLAUDE_SKILL_DIR}/scripts/validate.sh"` (ou com `--static-only` para pular o Gradle).
2. Rode `./gradlew integrationTest`.
3. Percorra o [checklist.md](checklist.md).
