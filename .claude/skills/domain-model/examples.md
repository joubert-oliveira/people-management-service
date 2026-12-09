# Exemplos: domain-model

Agregado fictício `Team` (um time com nome único e status ativo ou arquivado). Não faz parte do produto: serve só para mostrar o padrão. Pacote base omitido nos comentários: `io.github.joubertoliveira.peoplemanagement`.

## Tipos comuns (criados uma vez, na primeira feature)

```java
// domain/shared/AggregateRoot.java
package io.github.joubertoliveira.peoplemanagement.domain.shared;

import io.github.joubertoliveira.peoplemanagement.domain.event.DomainEvent;
import java.util.ArrayList;
import java.util.List;

public abstract class AggregateRoot {

  private final List<DomainEvent> domainEvents = new ArrayList<>();

  protected void registerEvent(DomainEvent event) {
    domainEvents.add(event);
  }

  /** Devolve os eventos registrados e esvazia a lista. */
  public List<DomainEvent> pullDomainEvents() {
    List<DomainEvent> events = List.copyOf(domainEvents);
    domainEvents.clear();
    return events;
  }
}
```

```java
// domain/event/DomainEvent.java
package io.github.joubertoliveira.peoplemanagement.domain.event;

import java.time.Instant;
import java.util.UUID;

/** Raiz selada: todo evento novo entra em permits, e a mensageria precisa mapeá-lo a um tópico. */
public sealed interface DomainEvent permits TeamCreatedEvent, TeamStatusChangedEvent {

  UUID eventId();

  Instant occurredAt();

  UUID aggregateId();
}
```

```java
// domain/exception/DomainException.java
package io.github.joubertoliveira.peoplemanagement.domain.exception;

/** Raiz selada: toda exceção nova entra em permits, e o tradutor da aplicação precisa tratá-la. */
public abstract sealed class DomainException extends RuntimeException
    permits InvalidDomainValueException, DuplicateTeamNameException {

  protected DomainException(String message) {
    super(message);
  }
}
```

```java
// domain/exception/InvalidDomainValueException.java
package io.github.joubertoliveira.peoplemanagement.domain.exception;

public final class InvalidDomainValueException extends DomainException {

  private final String field;

  public InvalidDomainValueException(String field, String message) {
    super(field + " " + message);
    this.field = field;
  }

  public String field() {
    return field;
  }
}
```

## Value objects

```java
// domain/model/TeamId.java
package io.github.joubertoliveira.peoplemanagement.domain.model;

import java.util.Objects;
import java.util.UUID;

public record TeamId(UUID value) {

  public TeamId {
    Objects.requireNonNull(value, "value");
  }

  public static TeamId newId() {
    return new TeamId(UUID.randomUUID());
  }
}
```

```java
// domain/model/TeamName.java
package io.github.joubertoliveira.peoplemanagement.domain.model;

import io.github.joubertoliveira.peoplemanagement.domain.exception.InvalidDomainValueException;
import java.util.Locale;

public record TeamName(String value) {

  private static final int MAX_LENGTH = 100;

  public TeamName {
    if (value == null || value.isBlank()) {
      throw new InvalidDomainValueException("name", "é obrigatório");
    }
    value = value.strip();
    if (value.length() > MAX_LENGTH) {
      throw new InvalidDomainValueException("name", "deve ter no máximo 100 caracteres");
    }
  }

  /** Forma usada na unicidade que ignora maiúsculas. */
  public String normalized() {
    return value.toLowerCase(Locale.ROOT);
  }
}
```

## Agregado

```java
// domain/model/Team.java
package io.github.joubertoliveira.peoplemanagement.domain.model;

import io.github.joubertoliveira.peoplemanagement.domain.event.TeamCreatedEvent;
import io.github.joubertoliveira.peoplemanagement.domain.event.TeamSnapshot;
import io.github.joubertoliveira.peoplemanagement.domain.event.TeamStatusChangedEvent;
import io.github.joubertoliveira.peoplemanagement.domain.shared.AggregateRoot;
import java.time.Instant;
import java.util.Objects;
import java.util.UUID;

public final class Team extends AggregateRoot {

  private final TeamId id;
  private final TeamName name;
  private TeamStatus status;
  private final Instant createdAt;

  private Team(TeamId id, TeamName name, TeamStatus status, Instant createdAt) {
    this.id = Objects.requireNonNull(id, "id");
    this.name = Objects.requireNonNull(name, "name");
    this.status = Objects.requireNonNull(status, "status");
    this.createdAt = Objects.requireNonNull(createdAt, "createdAt");
  }

  public static Team create(TeamName name, Instant now) {
    Team team = new Team(TeamId.newId(), name, TeamStatus.ACTIVE, now);
    team.registerEvent(new TeamCreatedEvent(UUID.randomUUID(), now, team.snapshot()));
    return team;
  }

  /** Reconstrói a partir da persistência, sem registrar eventos. */
  public static Team restore(TeamId id, TeamName name, TeamStatus status, Instant createdAt) {
    return new Team(id, name, status, createdAt);
  }

  /** Arquiva o time. Arquivar de novo não muda nada e não gera evento. */
  public void archive(Instant now) {
    if (status == TeamStatus.ARCHIVED) {
      return;
    }
    TeamStatus previous = status;
    status = TeamStatus.ARCHIVED;
    registerEvent(new TeamStatusChangedEvent(UUID.randomUUID(), now, snapshot(), previous, status));
  }

  public TeamSnapshot snapshot() {
    return new TeamSnapshot(id.value(), name.value(), status.name(), createdAt);
  }

  public TeamId id() {
    return id;
  }

  public TeamName name() {
    return name;
  }

  public TeamStatus status() {
    return status;
  }

  public Instant createdAt() {
    return createdAt;
  }
}
```

```java
// domain/model/TeamStatus.java
package io.github.joubertoliveira.peoplemanagement.domain.model;

public enum TeamStatus {
  ACTIVE,
  ARCHIVED
}
```

## Eventos

```java
// domain/event/TeamSnapshot.java
package io.github.joubertoliveira.peoplemanagement.domain.event;

import java.time.Instant;
import java.util.UUID;

public record TeamSnapshot(UUID id, String name, String status, Instant createdAt) {}
```

```java
// domain/event/TeamCreatedEvent.java
package io.github.joubertoliveira.peoplemanagement.domain.event;

import java.time.Instant;
import java.util.UUID;

public record TeamCreatedEvent(UUID eventId, Instant occurredAt, TeamSnapshot team)
    implements DomainEvent {

  @Override
  public UUID aggregateId() {
    return team.id();
  }
}
```

```java
// domain/event/TeamStatusChangedEvent.java
package io.github.joubertoliveira.peoplemanagement.domain.event;

import io.github.joubertoliveira.peoplemanagement.domain.model.TeamStatus;
import java.time.Instant;
import java.util.UUID;

public record TeamStatusChangedEvent(
    UUID eventId,
    Instant occurredAt,
    TeamSnapshot team,
    TeamStatus previousStatus,
    TeamStatus newStatus)
    implements DomainEvent {

  @Override
  public UUID aggregateId() {
    return team.id();
  }
}
```

## Porta de saída e unicidade

```java
// domain/port/TeamRepository.java
package io.github.joubertoliveira.peoplemanagement.domain.port;

import io.github.joubertoliveira.peoplemanagement.domain.model.Team;
import io.github.joubertoliveira.peoplemanagement.domain.model.TeamId;
import java.util.Optional;

public interface TeamRepository {

  Team save(Team team);

  Optional<Team> findById(TeamId id);

  boolean existsByNormalizedName(String normalizedName);
}
```

```java
// domain/exception/DuplicateTeamNameException.java
package io.github.joubertoliveira.peoplemanagement.domain.exception;

public final class DuplicateTeamNameException extends DomainException {

  public DuplicateTeamNameException() {
    super("Já existe um time com este nome.");
  }
}
```

```java
// domain/service/TeamNameUniquenessService.java
package io.github.joubertoliveira.peoplemanagement.domain.service;

import io.github.joubertoliveira.peoplemanagement.domain.exception.DuplicateTeamNameException;
import io.github.joubertoliveira.peoplemanagement.domain.model.TeamName;
import io.github.joubertoliveira.peoplemanagement.domain.port.TeamRepository;

public class TeamNameUniquenessService {

  private final TeamRepository teams;

  public TeamNameUniquenessService(TeamRepository teams) {
    this.teams = teams;
  }

  public void ensureAvailable(TeamName name) {
    if (teams.existsByNormalizedName(name.normalized())) {
      throw new DuplicateTeamNameException();
    }
  }
}
```

O bean do serviço é declarado em `infrastructure.config` (exemplo na skill `persistence-adapter`), porque o domínio não usa anotações.

## Testes

```java
// src/test/java/.../domain/model/TeamTest.java
package io.github.joubertoliveira.peoplemanagement.domain.model;

import static org.assertj.core.api.Assertions.assertThat;

import io.github.joubertoliveira.peoplemanagement.domain.event.TeamCreatedEvent;
import io.github.joubertoliveira.peoplemanagement.domain.event.TeamStatusChangedEvent;
import java.time.Instant;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

class TeamTest {

  private static final Instant NOW = Instant.parse("2026-12-01T12:00:00Z");

  @Test
  @DisplayName("cria time ativo e registra o evento de criação")
  void createsActiveTeamAndRegistersCreatedEvent() {
    Team team = Team.create(new TeamName("Time Fictício"), NOW);

    assertThat(team.status()).isEqualTo(TeamStatus.ACTIVE);
    assertThat(team.pullDomainEvents()).singleElement().isInstanceOf(TeamCreatedEvent.class);
  }

  @Test
  @DisplayName("arquivar time ativo registra a mudança de status")
  void archivingActiveTeamRegistersStatusChange() {
    Team team = Team.create(new TeamName("Time Fictício"), NOW);
    team.pullDomainEvents();

    team.archive(NOW);

    assertThat(team.pullDomainEvents())
        .singleElement()
        .isInstanceOfSatisfying(
            TeamStatusChangedEvent.class,
            event -> {
              assertThat(event.previousStatus()).isEqualTo(TeamStatus.ACTIVE);
              assertThat(event.newStatus()).isEqualTo(TeamStatus.ARCHIVED);
            });
  }

  @Test
  @DisplayName("arquivar time já arquivado não gera evento")
  void archivingArchivedTeamRegistersNothing() {
    Team team =
        Team.restore(TeamId.newId(), new TeamName("Time Fictício"), TeamStatus.ARCHIVED, NOW);

    team.archive(NOW);

    assertThat(team.pullDomainEvents()).isEmpty();
  }
}
```

No teste do serviço de unicidade, substitua a porta por um dublê do Mockito (`mock(TeamRepository.class)`) e confira os dois caminhos: nome livre não lança nada; nome existente lança `DuplicateTeamNameException`.
