# Exemplos: rest-adapter

Rota fictícia `POST /api/v1/teams`, sobre o caso de uso `CreateTeamUseCase` da skill `application-use-case`. Pacote base omitido nos comentários: `io.github.joubertoliveira.peoplemanagement`.

## Requisição e resposta

```java
// interfaces/rest/request/CreateTeamRequest.java
package io.github.joubertoliveira.peoplemanagement.interfaces.rest.request;

import io.github.joubertoliveira.peoplemanagement.application.command.CreateTeamCommand;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record CreateTeamRequest(@NotBlank @Size(max = 100) String name) {

  public CreateTeamCommand toCommand() {
    return new CreateTeamCommand(name);
  }
}
```

```java
// interfaces/rest/response/TeamResponse.java
package io.github.joubertoliveira.peoplemanagement.interfaces.rest.response;

import io.github.joubertoliveira.peoplemanagement.application.dto.TeamView;
import java.time.Instant;
import java.util.UUID;

public record TeamResponse(UUID id, String name, String status, Instant createdAt) {

  public static TeamResponse from(TeamView view) {
    return new TeamResponse(view.id(), view.name(), view.status(), view.createdAt());
  }
}
```

## Controller

```java
// interfaces/rest/controller/TeamController.java
package io.github.joubertoliveira.peoplemanagement.interfaces.rest.controller;

import io.github.joubertoliveira.peoplemanagement.application.dto.TeamView;
import io.github.joubertoliveira.peoplemanagement.application.port.in.CreateTeamUseCase;
import io.github.joubertoliveira.peoplemanagement.interfaces.rest.request.CreateTeamRequest;
import io.github.joubertoliveira.peoplemanagement.interfaces.rest.response.TeamResponse;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import java.net.URI;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

@RestController
@RequestMapping("/api/v1/teams")
@Tag(name = "Times")
public class TeamController {

  private final CreateTeamUseCase createTeam;

  public TeamController(CreateTeamUseCase createTeam) {
    this.createTeam = createTeam;
  }

  @PostMapping
  @Operation(summary = "Cria um time")
  @ApiResponse(responseCode = "201", description = "Time criado")
  @ApiResponse(responseCode = "400", description = "Dados inválidos")
  @ApiResponse(responseCode = "409", description = "Nome já usado")
  public ResponseEntity<TeamResponse> create(@Valid @RequestBody CreateTeamRequest request) {
    TeamView view = createTeam.create(request.toCommand());
    URI location =
        ServletUriComponentsBuilder.fromCurrentRequest()
            .path("/{id}")
            .buildAndExpand(view.id())
            .toUri();
    return ResponseEntity.created(location).body(TeamResponse.from(view));
  }
}
```

## Tratamento de erros (criado uma vez, na primeira feature)

```java
// interfaces/rest/error/ProblemCatalog.java
package io.github.joubertoliveira.peoplemanagement.interfaces.rest.error;

import io.github.joubertoliveira.peoplemanagement.application.exception.ErrorCode;
import java.util.Locale;

/** Título e detalhe de cada erro. O switch cobre o enum inteiro: um ErrorCode novo sem texto não compila. */
final class ProblemCatalog {

  record Problem(String title, String detail) {}

  private ProblemCatalog() {}

  static Problem of(ErrorCode code) {
    return switch (code) {
      case VALIDATION_ERROR -> new Problem("Dados inválidos", "A requisição tem campos inválidos.");
      case DUPLICATE_TEAM_NAME ->
          new Problem("Nome de time já cadastrado", "Já existe um time com este nome.");
      case TEAM_NOT_FOUND -> new Problem("Time não encontrado", "Não existe time com este id.");
    };
  }

  /** DUPLICATE_TEAM_NAME vira /problems/duplicate-team-name. */
  static String type(ErrorCode code) {
    return "/problems/" + code.name().toLowerCase(Locale.ROOT).replace('_', '-');
  }
}
```

```java
// interfaces/rest/error/ApiExceptionHandler.java
package io.github.joubertoliveira.peoplemanagement.interfaces.rest.error;

import io.github.joubertoliveira.peoplemanagement.application.exception.ApplicationException;
import io.github.joubertoliveira.peoplemanagement.application.exception.ErrorCode;
import jakarta.servlet.http.HttpServletRequest;
import java.net.URI;
import java.util.List;
import java.util.Map;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;

@RestControllerAdvice
public class ApiExceptionHandler {

  private static final Logger log = LoggerFactory.getLogger(ApiExceptionHandler.class);

  @ExceptionHandler(ApplicationException.class)
  ProblemDetail handleApplication(ApplicationException e, HttpServletRequest request) {
    ProblemDetail problem = problem(e.code(), request);
    if (e.field() != null) {
      problem.setProperty("errors", List.of(Map.of("field", e.field(), "message", e.getMessage())));
    }
    return problem;
  }

  @ExceptionHandler(MethodArgumentNotValidException.class)
  ProblemDetail handleInvalidBody(MethodArgumentNotValidException e, HttpServletRequest request) {
    ProblemDetail problem = problem(ErrorCode.VALIDATION_ERROR, request);
    problem.setProperty(
        "errors",
        e.getBindingResult().getFieldErrors().stream()
            .map(error -> Map.of("field", error.getField(), "message", error.getDefaultMessage()))
            .toList());
    return problem;
  }

  @ExceptionHandler({
    HttpMessageNotReadableException.class,
    MethodArgumentTypeMismatchException.class
  })
  ProblemDetail handleUnreadable(Exception e, HttpServletRequest request) {
    return problem(ErrorCode.VALIDATION_ERROR, request);
  }

  @ExceptionHandler(Exception.class)
  ProblemDetail handleUnexpected(Exception e, HttpServletRequest request) {
    log.error("Erro inesperado em {}", request.getRequestURI(), e);
    ProblemDetail problem = ProblemDetail.forStatus(HttpStatus.INTERNAL_SERVER_ERROR);
    problem.setTitle("Erro inesperado");
    problem.setInstance(URI.create(request.getRequestURI()));
    return problem;
  }

  private static ProblemDetail problem(ErrorCode code, HttpServletRequest request) {
    ProblemCatalog.Problem text = ProblemCatalog.of(code);
    ProblemDetail problem = ProblemDetail.forStatusAndDetail(status(code), text.detail());
    problem.setType(URI.create(ProblemCatalog.type(code)));
    problem.setTitle(text.title());
    problem.setInstance(URI.create(request.getRequestURI()));
    return problem;
  }

  private static HttpStatus status(ErrorCode code) {
    return switch (code.category()) {
      case INVALID -> HttpStatus.BAD_REQUEST;
      case NOT_FOUND -> HttpStatus.NOT_FOUND;
      case CONFLICT -> HttpStatus.CONFLICT;
      case UNPROCESSABLE -> HttpStatus.UNPROCESSABLE_CONTENT;
    };
  }
}
```

O log de erro inesperado registra só a rota e a exceção, nunca o corpo da requisição (ADR-0009). Se `HttpStatus.UNPROCESSABLE_CONTENT` não existir na versão do Spring, use `HttpStatus.UNPROCESSABLE_ENTITY`.

## Teste do controller

```java
// src/test/java/.../interfaces/rest/controller/TeamControllerTest.java
package io.github.joubertoliveira.peoplemanagement.interfaces.rest.controller;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import io.github.joubertoliveira.peoplemanagement.application.dto.TeamView;
import io.github.joubertoliveira.peoplemanagement.application.exception.ApplicationException;
import io.github.joubertoliveira.peoplemanagement.application.exception.ErrorCode;
import io.github.joubertoliveira.peoplemanagement.application.port.in.CreateTeamUseCase;
import io.github.joubertoliveira.peoplemanagement.interfaces.rest.error.ApiExceptionHandler;
import java.time.Instant;
import java.util.UUID;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

class TeamControllerTest {

  private final CreateTeamUseCase createTeam = mock(CreateTeamUseCase.class);
  private final MockMvc mvc =
      MockMvcBuilders.standaloneSetup(new TeamController(createTeam))
          .setControllerAdvice(new ApiExceptionHandler())
          .build();

  @Test
  @DisplayName("cria o time e responde 201 com Location")
  void createsTeam() throws Exception {
    UUID id = UUID.randomUUID();
    when(createTeam.create(any()))
        .thenReturn(new TeamView(id, "Time Fictício", "ACTIVE", Instant.parse("2026-12-01T12:00:00Z")));

    mvc.perform(
            post("/api/v1/teams")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"name\": \"Time Fictício\"}"))
        .andExpect(status().isCreated())
        .andExpect(header().string("Location", "http://localhost/api/v1/teams/" + id))
        .andExpect(jsonPath("$.status").value("ACTIVE"));
  }

  @Test
  @DisplayName("nome em branco responde 400 com a lista de erros")
  void blankNameIsRejected() throws Exception {
    mvc.perform(
            post("/api/v1/teams")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"name\": \" \"}"))
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.type").value("/problems/validation-error"))
        .andExpect(jsonPath("$.errors[0].field").value("name"));
  }

  @Test
  @DisplayName("nome já usado responde 409")
  void duplicateNameIsConflict() throws Exception {
    when(createTeam.create(any()))
        .thenThrow(new ApplicationException(ErrorCode.DUPLICATE_TEAM_NAME, "duplicado"));

    mvc.perform(
            post("/api/v1/teams")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"name\": \"Time Fictício\"}"))
        .andExpect(status().isConflict())
        .andExpect(jsonPath("$.type").value("/problems/duplicate-team-name"));
  }
}
```

## Teste de integração da rota

```java
// src/test/java/.../interfaces/rest/controller/TeamApiIntegrationTest.java
@Tag("integration")
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
@Import(TestcontainersConfiguration.class)
class TeamApiIntegrationTest {

  @Value("${local.server.port}")
  private int port;

  private RestClient client() {
    return RestClient.builder()
        .baseUrl("http://localhost:" + port)
        .defaultStatusHandler(HttpStatusCode::isError, (request, response) -> {})
        .build();
  }

  @Test
  @DisplayName("CA-xx: nome repetido, com outra caixa, responde 409")
  void duplicateNameIsRejected() {
    String body = "{\"name\": \"Time Fictício\"}";
    client().post().uri("/api/v1/teams").contentType(MediaType.APPLICATION_JSON).body(body)
        .retrieve().toBodilessEntity();

    ResponseEntity<String> response =
        client().post().uri("/api/v1/teams").contentType(MediaType.APPLICATION_JSON)
            .body("{\"name\": \"TIME FICTÍCIO\"}")
            .retrieve().toEntity(String.class);

    assertThat(response.getStatusCode().value()).isEqualTo(409);
    assertThat(response.getBody()).contains("/problems/duplicate-team-name");
  }
}
```
