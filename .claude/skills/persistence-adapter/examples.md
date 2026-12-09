# Exemplos: persistence-adapter

Persistência do agregado fictício `Team` (skill `domain-model`). Pacote base omitido nos comentários: `io.github.joubertoliveira.peoplemanagement`.

## Migration

```sql
-- src/main/resources/db/migration/V1__create_teams.sql
create table teams (
    id              uuid                     not null,
    name            varchar(100)             not null,
    normalized_name varchar(100)             not null,
    status          varchar(10)              not null,
    created_at      timestamp with time zone not null,
    constraint pk_teams primary key (id),
    constraint uk_teams_normalized_name unique (normalized_name),
    constraint ck_teams_status check (status in ('ACTIVE', 'ARCHIVED'))
);

create index ix_teams_name_id on teams (name, id);
```

## Entidade JPA

```java
// infrastructure/persistence/entity/TeamJpaEntity.java
package io.github.joubertoliveira.peoplemanagement.infrastructure.persistence.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "teams")
public class TeamJpaEntity {

  @Id private UUID id;

  @Column(name = "name", nullable = false, length = 100)
  private String name;

  @Column(name = "normalized_name", nullable = false, length = 100)
  private String normalizedName;

  @Column(name = "status", nullable = false, length = 10)
  private String status;

  @Column(name = "created_at", nullable = false)
  private Instant createdAt;

  protected TeamJpaEntity() {}

  public TeamJpaEntity(
      UUID id, String name, String normalizedName, String status, Instant createdAt) {
    this.id = id;
    this.name = name;
    this.normalizedName = normalizedName;
    this.status = status;
    this.createdAt = createdAt;
  }

  public UUID getId() {
    return id;
  }

  public String getName() {
    return name;
  }

  public String getNormalizedName() {
    return normalizedName;
  }

  public String getStatus() {
    return status;
  }

  public Instant getCreatedAt() {
    return createdAt;
  }
}
```

## Repositório Spring Data

```java
// infrastructure/persistence/repository/TeamJpaRepository.java
package io.github.joubertoliveira.peoplemanagement.infrastructure.persistence.repository;

import io.github.joubertoliveira.peoplemanagement.infrastructure.persistence.entity.TeamJpaEntity;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface TeamJpaRepository extends JpaRepository<TeamJpaEntity, UUID> {

  boolean existsByNormalizedName(String normalizedName);
}
```

## Mapper

```java
// infrastructure/persistence/mapper/TeamMapper.java
package io.github.joubertoliveira.peoplemanagement.infrastructure.persistence.mapper;

import io.github.joubertoliveira.peoplemanagement.domain.model.Team;
import io.github.joubertoliveira.peoplemanagement.domain.model.TeamId;
import io.github.joubertoliveira.peoplemanagement.domain.model.TeamName;
import io.github.joubertoliveira.peoplemanagement.domain.model.TeamStatus;
import io.github.joubertoliveira.peoplemanagement.infrastructure.persistence.entity.TeamJpaEntity;

public final class TeamMapper {

  private TeamMapper() {}

  public static TeamJpaEntity toEntity(Team team) {
    return new TeamJpaEntity(
        team.id().value(),
        team.name().value(),
        team.name().normalized(),
        team.status().name(),
        team.createdAt());
  }

  public static Team toDomain(TeamJpaEntity entity) {
    return Team.restore(
        new TeamId(entity.getId()),
        new TeamName(entity.getName()),
        TeamStatus.valueOf(entity.getStatus()),
        entity.getCreatedAt());
  }
}
```

## Adaptador

```java
// infrastructure/persistence/adapter/TeamPersistenceAdapter.java
package io.github.joubertoliveira.peoplemanagement.infrastructure.persistence.adapter;

import io.github.joubertoliveira.peoplemanagement.domain.exception.DuplicateTeamNameException;
import io.github.joubertoliveira.peoplemanagement.domain.model.Team;
import io.github.joubertoliveira.peoplemanagement.domain.model.TeamId;
import io.github.joubertoliveira.peoplemanagement.domain.port.TeamRepository;
import io.github.joubertoliveira.peoplemanagement.infrastructure.persistence.mapper.TeamMapper;
import io.github.joubertoliveira.peoplemanagement.infrastructure.persistence.repository.TeamJpaRepository;
import java.util.Locale;
import java.util.Optional;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.stereotype.Component;

@Component
public class TeamPersistenceAdapter implements TeamRepository {

  private final TeamJpaRepository jpa;

  public TeamPersistenceAdapter(TeamJpaRepository jpa) {
    this.jpa = jpa;
  }

  @Override
  public Team save(Team team) {
    try {
      return TeamMapper.toDomain(jpa.saveAndFlush(TeamMapper.toEntity(team)));
    } catch (DataIntegrityViolationException e) {
      if (violates(e, "uk_teams_normalized_name")) {
        throw new DuplicateTeamNameException();
      }
      throw e;
    }
  }

  @Override
  public Optional<Team> findById(TeamId id) {
    return jpa.findById(id.value()).map(TeamMapper::toDomain);
  }

  @Override
  public boolean existsByNormalizedName(String normalizedName) {
    return jpa.existsByNormalizedName(normalizedName);
  }

  /** O H2 devolve o nome da constraint em maiúsculas; o PostgreSQL, em minúsculas. */
  private static boolean violates(DataIntegrityViolationException e, String constraint) {
    String message = String.valueOf(e.getMostSpecificCause().getMessage());
    return message.toLowerCase(Locale.ROOT).contains(constraint);
  }
}
```

Para uma consulta paginada, o adaptador converte os tipos do domínio nos do Spring Data:

```java
PageRequest pageable =
    PageRequest.of(query.page(), query.size(), Sort.by("name").and(Sort.by("id")));
Page<TeamJpaEntity> page = jpa.findByStatus(status, pageable);
return new PageResult<>(
    page.getContent().stream().map(TeamMapper::toDomain).toList(),
    page.getNumber(),
    page.getSize(),
    page.getTotalElements(),
    page.getTotalPages());
```

Como o id vem do domínio, o Spring Data trata toda gravação como atualização e faz um `SELECT` antes do `INSERT`. É aceitável no volume deste serviço; se pesar, a entidade pode implementar `Persistable<UUID>`.

## Beans

```java
// infrastructure/config/DomainServicesConfig.java
package io.github.joubertoliveira.peoplemanagement.infrastructure.config;

import io.github.joubertoliveira.peoplemanagement.domain.port.TeamRepository;
import io.github.joubertoliveira.peoplemanagement.domain.service.TeamNameUniquenessService;
import java.time.Clock;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration(proxyBeanMethods = false)
public class DomainServicesConfig {

  @Bean
  Clock clock() {
    return Clock.systemUTC();
  }

  @Bean
  TeamNameUniquenessService teamNameUniquenessService(TeamRepository teams) {
    return new TeamNameUniquenessService(teams);
  }
}
```

## Testes

```java
// src/test/java/.../infrastructure/persistence/mapper/TeamMapperTest.java
package io.github.joubertoliveira.peoplemanagement.infrastructure.persistence.mapper;

import static org.assertj.core.api.Assertions.assertThat;

import io.github.joubertoliveira.peoplemanagement.domain.model.Team;
import io.github.joubertoliveira.peoplemanagement.domain.model.TeamName;
import java.time.Instant;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

class TeamMapperTest {

  @Test
  @DisplayName("ida e volta pelo mapper preserva todos os campos")
  void roundTripKeepsAllFields() {
    Team team = Team.create(new TeamName("Time Fictício"), Instant.parse("2026-12-01T12:00:00Z"));

    Team restored = TeamMapper.toDomain(TeamMapper.toEntity(team));

    assertThat(restored.snapshot()).isEqualTo(team.snapshot());
  }
}
```

```java
// src/test/java/.../infrastructure/persistence/adapter/TeamPersistenceAdapterIntegrationTest.java
package io.github.joubertoliveira.peoplemanagement.infrastructure.persistence.adapter;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import io.github.joubertoliveira.peoplemanagement.TestcontainersConfiguration;
import io.github.joubertoliveira.peoplemanagement.domain.exception.DuplicateTeamNameException;
import io.github.joubertoliveira.peoplemanagement.domain.model.Team;
import io.github.joubertoliveira.peoplemanagement.domain.model.TeamName;
import java.time.Instant;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.transaction.annotation.Transactional;

@Tag("integration")
@SpringBootTest
@Import(TestcontainersConfiguration.class)
@Transactional
class TeamPersistenceAdapterIntegrationTest {

  private static final Instant NOW = Instant.parse("2026-12-01T12:00:00Z");

  @Autowired private TeamPersistenceAdapter adapter;

  @Test
  @DisplayName("salva e busca o time pelo id")
  void savesAndFindsById() {
    Team team = Team.create(new TeamName("Time Fictício"), NOW);

    adapter.save(team);

    assertThat(adapter.findById(team.id())).get().extracting(Team::snapshot)
        .isEqualTo(team.snapshot());
  }

  @Test
  @DisplayName("nome repetido com outra caixa viola a constraint e vira exceção de domínio")
  void duplicateNormalizedNameIsTranslated() {
    adapter.save(Team.create(new TeamName("Time Fictício"), NOW));

    assertThatThrownBy(() -> adapter.save(Team.create(new TeamName("TIME FICTÍCIO"), NOW)))
        .isInstanceOf(DuplicateTeamNameException.class);
  }
}
```
