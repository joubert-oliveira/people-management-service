# Exemplos: application-use-case

Caso de uso fictício "criar time", sobre o agregado `Team` da skill `domain-model`. Pacote base omitido nos comentários: `io.github.joubertoliveira.peoplemanagement`.

## Erros (criados uma vez, na primeira feature)

```java
// application/exception/ErrorCode.java
package io.github.joubertoliveira.peoplemanagement.application.exception;

public enum ErrorCode {
  VALIDATION_ERROR(Category.INVALID),
  DUPLICATE_TEAM_NAME(Category.CONFLICT),
  TEAM_NOT_FOUND(Category.NOT_FOUND);

  public enum Category {
    INVALID,
    NOT_FOUND,
    CONFLICT,
    UNPROCESSABLE
  }

  private final Category category;

  ErrorCode(Category category) {
    this.category = category;
  }

  public Category category() {
    return category;
  }
}
```

```java
// application/exception/ApplicationException.java
package io.github.joubertoliveira.peoplemanagement.application.exception;

public class ApplicationException extends RuntimeException {

  private final ErrorCode code;
  private final String field;

  public ApplicationException(ErrorCode code, String message) {
    this(code, message, null, null);
  }

  public ApplicationException(ErrorCode code, String message, String field, Throwable cause) {
    super(message, cause);
    this.code = code;
    this.field = field;
  }

  public ErrorCode code() {
    return code;
  }

  /** Campo inválido, quando o erro é de validação; senão, null. */
  public String field() {
    return field;
  }
}
```

```java
// application/exception/DomainExceptionTranslator.java
package io.github.joubertoliveira.peoplemanagement.application.exception;

import io.github.joubertoliveira.peoplemanagement.domain.exception.DomainException;
import io.github.joubertoliveira.peoplemanagement.domain.exception.DuplicateTeamNameException;
import io.github.joubertoliveira.peoplemanagement.domain.exception.InvalidDomainValueException;

public final class DomainExceptionTranslator {

  private DomainExceptionTranslator() {}

  /** O switch cobre a classe selada inteira: uma exceção nova sem caso aqui não compila. */
  public static ApplicationException translate(DomainException exception) {
    return switch (exception) {
      case InvalidDomainValueException e ->
          new ApplicationException(ErrorCode.VALIDATION_ERROR, e.getMessage(), e.field(), e);
      case DuplicateTeamNameException e ->
          new ApplicationException(ErrorCode.DUPLICATE_TEAM_NAME, e.getMessage(), null, e);
    };
  }
}
```

## Porta de entrada, comando e DTO

```java
// application/port/in/CreateTeamUseCase.java
package io.github.joubertoliveira.peoplemanagement.application.port.in;

import io.github.joubertoliveira.peoplemanagement.application.command.CreateTeamCommand;
import io.github.joubertoliveira.peoplemanagement.application.dto.TeamView;

public interface CreateTeamUseCase {

  TeamView create(CreateTeamCommand command);
}
```

```java
// application/command/CreateTeamCommand.java
package io.github.joubertoliveira.peoplemanagement.application.command;

public record CreateTeamCommand(String name) {}
```

```java
// application/dto/TeamView.java
package io.github.joubertoliveira.peoplemanagement.application.dto;

import io.github.joubertoliveira.peoplemanagement.domain.model.Team;
import java.time.Instant;
import java.util.UUID;

public record TeamView(UUID id, String name, String status, Instant createdAt) {

  public static TeamView from(Team team) {
    return new TeamView(
        team.id().value(), team.name().value(), team.status().name(), team.createdAt());
  }
}
```

## Implementação

```java
// application/service/CreateTeamService.java
package io.github.joubertoliveira.peoplemanagement.application.service;

import io.github.joubertoliveira.peoplemanagement.application.command.CreateTeamCommand;
import io.github.joubertoliveira.peoplemanagement.application.dto.TeamView;
import io.github.joubertoliveira.peoplemanagement.application.exception.DomainExceptionTranslator;
import io.github.joubertoliveira.peoplemanagement.application.port.in.CreateTeamUseCase;
import io.github.joubertoliveira.peoplemanagement.domain.exception.DomainException;
import io.github.joubertoliveira.peoplemanagement.domain.model.Team;
import io.github.joubertoliveira.peoplemanagement.domain.model.TeamName;
import io.github.joubertoliveira.peoplemanagement.domain.port.DomainEventOutbox;
import io.github.joubertoliveira.peoplemanagement.domain.port.TeamRepository;
import io.github.joubertoliveira.peoplemanagement.domain.service.TeamNameUniquenessService;
import java.time.Clock;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class CreateTeamService implements CreateTeamUseCase {

  private final TeamRepository teams;
  private final TeamNameUniquenessService uniqueness;
  private final DomainEventOutbox outbox;
  private final Clock clock;

  public CreateTeamService(
      TeamRepository teams,
      TeamNameUniquenessService uniqueness,
      DomainEventOutbox outbox,
      Clock clock) {
    this.teams = teams;
    this.uniqueness = uniqueness;
    this.outbox = outbox;
    this.clock = clock;
  }

  @Override
  @Transactional
  public TeamView create(CreateTeamCommand command) {
    try {
      TeamName name = new TeamName(command.name());
      uniqueness.ensureAvailable(name);
      Team team = Team.create(name, clock.instant());
      Team saved = teams.save(team);
      outbox.append(team.pullDomainEvents());
      return TeamView.from(saved);
    } catch (DomainException e) {
      throw DomainExceptionTranslator.translate(e);
    }
  }
}
```

Num caso de uso que busca o agregado antes de operar, o erro de busca vem da própria aplicação:

```java
Team team =
    teams
        .findById(new TeamId(command.teamId()))
        .orElseThrow(
            () -> new ApplicationException(ErrorCode.TEAM_NOT_FOUND, "Time não encontrado."));
```

O `DomainEventOutbox` é uma porta de saída do domínio (`void append(List<DomainEvent> events)`), implementada pela skill `messaging-adapter`. Antes do PR 11, a implementação só grava na tabela `outbox_events`.

## Teste unitário

```java
// src/test/java/.../application/service/CreateTeamServiceTest.java
package io.github.joubertoliveira.peoplemanagement.application.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyList;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import io.github.joubertoliveira.peoplemanagement.application.command.CreateTeamCommand;
import io.github.joubertoliveira.peoplemanagement.application.exception.ApplicationException;
import io.github.joubertoliveira.peoplemanagement.application.exception.ErrorCode;
import io.github.joubertoliveira.peoplemanagement.domain.model.Team;
import io.github.joubertoliveira.peoplemanagement.domain.port.DomainEventOutbox;
import io.github.joubertoliveira.peoplemanagement.domain.port.TeamRepository;
import io.github.joubertoliveira.peoplemanagement.domain.service.TeamNameUniquenessService;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

class CreateTeamServiceTest {

  private final TeamRepository teams = mock(TeamRepository.class);
  private final DomainEventOutbox outbox = mock(DomainEventOutbox.class);
  private final Clock clock = Clock.fixed(Instant.parse("2026-12-01T12:00:00Z"), ZoneOffset.UTC);
  private final CreateTeamService service =
      new CreateTeamService(teams, new TeamNameUniquenessService(teams), outbox, clock);

  @Test
  @DisplayName("cria o time, salva e entrega o evento ao Outbox")
  void createsTeamAndAppendsEvent() {
    when(teams.save(any(Team.class))).thenAnswer(invocation -> invocation.getArgument(0));

    var view = service.create(new CreateTeamCommand("Time Fictício"));

    assertThat(view.status()).isEqualTo("ACTIVE");
    assertThat(view.createdAt()).isEqualTo(Instant.parse("2026-12-01T12:00:00Z"));
    verify(outbox).append(anyList());
  }

  @Test
  @DisplayName("nome já usado vira erro de conflito e nada é salvo")
  void duplicateNameIsTranslatedAndNothingIsSaved() {
    when(teams.existsByNormalizedName("time fictício")).thenReturn(true);

    assertThatThrownBy(() -> service.create(new CreateTeamCommand("Time Fictício")))
        .isInstanceOfSatisfying(
            ApplicationException.class,
            e -> assertThat(e.code()).isEqualTo(ErrorCode.DUPLICATE_TEAM_NAME));
    verify(teams, never()).save(any());
    verify(outbox, never()).append(anyList());
  }
}
```
