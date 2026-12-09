# Exemplos: messaging-adapter

Fluxo dos eventos do agregado fictício `Team` (skill `domain-model`). Pacote base omitido nos comentários: `io.github.joubertoliveira.peoplemanagement`.

> Exemplo da v1, escrito antes de existir código de mensageria. Os detalhes de API do Kafka (`KafkaTemplate`, `@KafkaListener`), do Jackson 3 (`tools.jackson`) e do Testcontainers Kafka devem ser confirmados ao usar a skill pela primeira vez; o que estiver diferente vira correção na v2 e intervenção no `AI_USAGE.md`.

No projeto real, os tópicos são `employee.created` e `employee.status-changed`, e os consumer groups são `people-management-service.employee-log` e `people-management-service.employee-history` (spec, seção 7).

## Migrations

```sql
-- V<n>__create_outbox_events.sql
create table outbox_events (
    event_id     uuid                     not null,
    aggregate_id uuid                     not null,
    event_type   varchar(100)             not null,
    topic        varchar(100)             not null,
    payload      text                     not null,
    occurred_at  timestamp with time zone not null,
    published_at timestamp with time zone,
    attempts     integer                  not null default 0,
    last_error   varchar(1000),
    constraint pk_outbox_events primary key (event_id)
);

create index ix_outbox_events_pending on outbox_events (published_at, occurred_at);
```

```sql
-- V<n>__create_team_events.sql (no projeto: employee_events)
create table team_events (
    event_id    uuid                     not null,
    team_id     uuid                     not null,
    event_type  varchar(100)             not null,
    occurred_at timestamp with time zone not null,
    payload     text                     not null,
    recorded_at timestamp with time zone not null,
    constraint pk_team_events primary key (event_id)
);

create index ix_team_events_team_id on team_events (team_id);
```

## Envelope, tipo e tópico

```java
// application/dto/EventEnvelope.java
package io.github.joubertoliveira.peoplemanagement.application.dto;

import java.time.Instant;
import java.util.Map;
import java.util.UUID;

public record EventEnvelope(
    UUID eventId,
    String eventType,
    int eventVersion,
    Instant occurredAt,
    UUID aggregateId,
    Map<String, Object> payload) {}
```

```java
// infrastructure/messaging/EventEnvelopeSerializer.java
package io.github.joubertoliveira.peoplemanagement.infrastructure.messaging;

import io.github.joubertoliveira.peoplemanagement.application.dto.EventEnvelope;
import io.github.joubertoliveira.peoplemanagement.domain.event.DomainEvent;
import io.github.joubertoliveira.peoplemanagement.domain.event.TeamCreatedEvent;
import io.github.joubertoliveira.peoplemanagement.domain.event.TeamSnapshot;
import io.github.joubertoliveira.peoplemanagement.domain.event.TeamStatusChangedEvent;
import java.util.LinkedHashMap;
import java.util.Map;
import org.springframework.stereotype.Component;
import tools.jackson.databind.json.JsonMapper;

@Component
public class EventEnvelopeSerializer {

  public record Serialized(String eventType, String topic, String json) {}

  private final JsonMapper json;

  public EventEnvelopeSerializer(JsonMapper json) {
    this.json = json;
  }

  /** O switch cobre a interface selada: um evento novo sem tipo e tópico não compila. */
  public Serialized serialize(DomainEvent event) {
    return switch (event) {
      case TeamCreatedEvent e -> build(e, "TeamCreated", "team.created", snapshot(e.team()));
      case TeamStatusChangedEvent e -> {
        Map<String, Object> payload = snapshot(e.team());
        payload.put("previousStatus", e.previousStatus().name());
        payload.put("newStatus", e.newStatus().name());
        yield build(e, "TeamStatusChanged", "team.status-changed", payload);
      }
    };
  }

  private Serialized build(DomainEvent event, String type, String topic, Map<String, Object> payload) {
    EventEnvelope envelope =
        new EventEnvelope(
            event.eventId(), type, 1, event.occurredAt(), event.aggregateId(), payload);
    return new Serialized(type, topic, json.writeValueAsString(envelope));
  }

  private static Map<String, Object> snapshot(TeamSnapshot team) {
    Map<String, Object> payload = new LinkedHashMap<>();
    payload.put("teamId", team.id());
    payload.put("name", team.name());
    payload.put("status", team.status());
    payload.put("createdAt", team.createdAt());
    return payload;
  }
}
```

## Gravação no Outbox

```java
// infrastructure/messaging/OutboxEventAdapter.java
@Component
public class OutboxEventAdapter implements DomainEventOutbox {

  private final OutboxEventJpaRepository outbox;
  private final EventEnvelopeSerializer serializer;

  // construtor omitido

  @Override
  public void append(List<DomainEvent> events) {
    for (DomainEvent event : events) {
      EventEnvelopeSerializer.Serialized serialized = serializer.serialize(event);
      outbox.save(
          new OutboxEventJpaEntity(
              event.eventId(),
              event.aggregateId(),
              serialized.eventType(),
              serialized.topic(),
              serialized.json(),
              event.occurredAt()));
    }
  }
}
```

A entidade `OutboxEventJpaEntity` segue a skill `persistence-adapter`, com dois métodos de negócio: `markPublished(Instant)` e `markFailed(String erro)`, que incrementa `attempts` e guarda o erro cortado em 1000 caracteres.

## Relay e publicadores

```java
// infrastructure/messaging/EventPublisher.java
public interface EventPublisher {

  /** Publica e só retorna depois da confirmação; lança exceção se falhar. */
  void publish(OutboxMessage message);

  record OutboxMessage(UUID eventId, String eventType, String topic, String key, String payload) {}
}
```

```java
// infrastructure/messaging/OutboxRelay.java
@Component
public class OutboxRelay {

  private final OutboxEventJpaRepository outbox;
  private final EventPublisher publisher;
  private final Clock clock;
  private final int batchSize;

  public OutboxRelay(
      OutboxEventJpaRepository outbox,
      EventPublisher publisher,
      Clock clock,
      @Value("${app.outbox.batch-size:100}") int batchSize) {
    // atribuições omitidas
  }

  @Scheduled(fixedDelayString = "${app.outbox.poll-interval:1000}")
  @Transactional
  public void publishPending() {
    for (OutboxEventJpaEntity event : outbox.findPending(PageRequest.of(0, batchSize))) {
      try {
        publisher.publish(
            new EventPublisher.OutboxMessage(
                event.getEventId(),
                event.getEventType(),
                event.getTopic(),
                event.getAggregateId().toString(),
                event.getPayload()));
        event.markPublished(clock.instant());
      } catch (RuntimeException e) {
        event.markFailed(e.getMessage());
        break; // não publica fora de ordem
      }
    }
  }
}
```

No repositório: `@Query("select e from OutboxEventJpaEntity e where e.publishedAt is null order by e.occurredAt") List<OutboxEventJpaEntity> findPending(Pageable pageable);`. O agendamento precisa de `@EnableScheduling` numa classe de `infrastructure.config`.

```java
// infrastructure/messaging/KafkaEventPublisher.java
@Component
@Profile("!standalone")
public class KafkaEventPublisher implements EventPublisher {

  private final KafkaTemplate<String, String> kafka;

  // construtor omitido

  @Override
  public void publish(OutboxMessage message) {
    ProducerRecord<String, String> record =
        new ProducerRecord<>(message.topic(), message.key(), message.payload());
    record.headers().add("eventId", message.eventId().toString().getBytes(StandardCharsets.UTF_8));
    record.headers().add("eventType", message.eventType().getBytes(StandardCharsets.UTF_8));
    try {
      kafka.send(record).get(10, TimeUnit.SECONDS);
    } catch (InterruptedException e) {
      Thread.currentThread().interrupt();
      throw new IllegalStateException("Publicação interrompida: " + message.eventId(), e);
    } catch (ExecutionException | TimeoutException e) {
      throw new IllegalStateException("Falha ao publicar o evento " + message.eventId(), e);
    }
  }
}
```

```java
// application/dto/PublishedEvent.java
package io.github.joubertoliveira.peoplemanagement.application.dto;

/** Evento publicado pelo Spring Events no perfil standalone: o mesmo JSON que iria para o Kafka. */
public record PublishedEvent(String json) {}
```

```java
// infrastructure/messaging/SpringEventPublisher.java
@Component
@Profile("standalone")
public class SpringEventPublisher implements EventPublisher {

  private final ApplicationEventPublisher events;

  // construtor omitido

  @Override
  public void publish(OutboxMessage message) {
    events.publishEvent(new PublishedEvent(message.payload()));
  }
}
```

A mensagem do Spring Events fica em `application.dto`, e não em `infrastructure.messaging`, porque o consumidor, em `interfaces`, só pode depender de `application` (ADR-0001).

Os tópicos são criados por beans `NewTopic` (`TopicBuilder.name("team.created").partitions(3).replicas(1).build()`) em `infrastructure.config` (premissa PT-06).

## Consumidores

```java
// interfaces/messaging/TeamHistoryKafkaConsumer.java
@Component
@Profile("!standalone")
public class TeamHistoryKafkaConsumer {

  private final RecordEventUseCase recordEvent;
  private final JsonMapper json;

  // construtor omitido

  @KafkaListener(
      topics = {"team.created", "team.status-changed"},
      groupId = "people-management-service.team-history")
  public void consume(String message) {
    recordEvent.record(json.readValue(message, EventEnvelope.class), message);
  }
}
```

```java
// interfaces/messaging/TeamHistorySpringConsumer.java
@Component
@Profile("standalone")
public class TeamHistorySpringConsumer {

  // dependências iguais às do consumidor Kafka

  @Async
  @EventListener
  public void on(PublishedEvent event) {
    recordEvent.record(json.readValue(event.json(), EventEnvelope.class), event.json());
  }
}
```

O consumidor de log tem a mesma forma, com outro `groupId` e chamando o caso de uso de log.

## Casos de uso

```java
// application/service/RecordEventService.java
@Service
public class RecordEventService implements RecordEventUseCase {

  private final EventHistoryRepository history;
  private final Clock clock;

  // construtor omitido

  @Override
  @Transactional
  public void record(EventEnvelope envelope, String rawJson) {
    if (history.existsByEventId(envelope.eventId())) {
      return; // entrega repetida: já registrado
    }
    history.save(
        new RecordedEvent(
            envelope.eventId(),
            envelope.aggregateId(),
            envelope.eventType(),
            envelope.occurredAt(),
            rawJson,
            clock.instant()));
  }
}
```

```java
// application/service/LogEventService.java
@Service
public class LogEventService implements LogEventUseCase {

  private static final Logger log = LoggerFactory.getLogger(LogEventService.class);

  @Override
  @Transactional(readOnly = true)
  public void log(EventEnvelope envelope) {
    log.info(
        "evento recebido eventId={} tipo={} agregado={} statusAnterior={} statusNovo={}",
        envelope.eventId(),
        envelope.eventType(),
        envelope.aggregateId(),
        envelope.payload().get("previousStatus"),
        envelope.payload().get("newStatus"));
  }
}
```

O `RecordedEvent` é um `record` em `domain.event` com os campos da tabela de histórico, e o `EventHistoryRepository` é uma porta em `domain.port`, implementada pela skill `persistence-adapter`. A tradução da violação de chave primária (corrida entre duas entregas) segue o mesmo padrão das constraints únicas.

## Testes de integração

- Kafka: `@Tag("integration")`, `@SpringBootTest`, `@Import` de uma configuração com um `KafkaContainer` do Testcontainers anotado com `@ServiceConnection`, ao lado do PostgreSQL. Confirme a imagem e a tag do Kafka ao implementar.
- Espera assíncrona com Awaitility (`await().atMost(Duration.ofSeconds(10)).untilAsserted(...)`).
- Entrega duplicada: envie o mesmo envelope duas vezes direto no tópico e confira uma única linha no histórico (CA-21).
- Log sem dados pessoais: capture a saída com `OutputCaptureExtension` e confira que o nome e o e-mail do teste não aparecem.
