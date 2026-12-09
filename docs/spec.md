# Spec técnica: people-management-service

> **Versão 1 (PR 3).** Contrato técnico derivado do PRD (`docs/prd.md`). Cada decisão tem um ADR em `docs/adr/`. As premissas técnicas da seção 13 foram redigidas pelo agente e aceitas pelo autor (AI_USAGE, D35).

## 1. Stack

| Item | Escolha | ADR |
|---|---|---|
| Linguagem e framework | Java 21, Spring Boot 4.2 | ADR-0017 |
| Build | Gradle com Kotlin DSL | ADR-0017 |
| Banco | PostgreSQL (padrão), H2 (perfil `standalone`) | ADR-0013 |
| Migrations | Flyway, em `src/main/resources/db/migration` | ADR-0013 |
| Mensageria | Kafka (padrão), Spring Events (perfil `standalone`) | ADR-0008, ADR-0012 |
| Documentação da API | springdoc-openapi, gerada a partir do código | ADR-0014 |
| Testes | JUnit 5, AssertJ, Mockito, Testcontainers (PostgreSQL e Kafka), ArchUnit | ADR-0018 |
| Qualidade | JaCoCo (80%), Spotless com google-java-format, GitHub Actions | ADR-0019 |

## 2. Arquitetura

Hexagonal, em quatro camadas (ADR-0001), no pacote base `io.github.joubertoliveira.peoplemanagement`:

| Camada | Pacote | Conteúdo |
|---|---|---|
| Domínio | `domain` | Agregados, value objects, eventos de domínio, serviços de domínio, portas de saída |
| Aplicação | `application` | Portas de entrada (casos de uso), implementações, comandos, consultas e DTOs de resposta |
| Infraestrutura | `infrastructure` | Adaptadores de saída: persistência JPA, Outbox, publicação no Kafka e em Spring Events, configuração |
| Interfaces | `interfaces` | Adaptadores de entrada: controllers REST, tratamento de erros, consumidores de eventos |

### Regras de dependência

Verificadas por ArchUnit no build (ADR-0019):

1. `domain` não depende de nenhuma outra camada nem de framework: nenhum import de `org.springframework`, `jakarta`, `javax.persistence`, `org.hibernate`, `com.fasterxml` ou `lombok`.
2. `application` depende só de `domain`. Pode usar Spring para `@Service` e `@Transactional` (ADR-0003).
3. `infrastructure` depende de `domain` e `application`, nunca de `interfaces`.
4. `interfaces` depende só de `application`. Controllers e consumidores não enxergam o domínio (ADR-0003).
5. Classes de `domain` não são anotadas com `@Entity`; entidades JPA vivem em `infrastructure.persistence` (ADR-0004).

### Pacotes (ADR-0023)

Dentro de cada camada, as classes são agrupadas por tipo: `domain.model`, `domain.event`, `domain.service`, `domain.exception`, `domain.port`, `domain.shared`; `application.port.in`, `application.service`, `application.command`, `application.dto`, `application.exception`; `infrastructure.persistence.{entity,repository,mapper,adapter}`, `infrastructure.messaging`, `infrastructure.config`; `interfaces.rest.{controller,request,response,error}`, `interfaces.messaging`.

### Portas (ADR-0002)

- **Saída, no domínio** (`domain.port`): `DepartmentRepository`, `PositionRepository`, `EmployeeRepository` e `DomainEventOutbox`. Implementadas em `infrastructure`.
- **Entrada, na aplicação** (`application.port.in`): uma interface por caso de uso (seção 5). Chamadas por `interfaces`.

## 3. Modelo de domínio

Os três agregados se referenciam apenas por id (ADR-0004).

### Department

| Elemento | Regra | PRD |
|---|---|---|
| `DepartmentId` | UUID gerado no domínio (ADR-0005) | |
| `DepartmentName` | Obrigatório, sem espaços nas pontas, até 100 caracteres. Igualdade ignora maiúsculas. | RN-01, P-03 |
| `CostCenterCode` | Obrigatório, texto livre sem espaços nas pontas, até 30 caracteres | RN-02 |

### Position

| Elemento | Regra | PRD |
|---|---|---|
| `PositionId` | UUID gerado no domínio | |
| `PositionTitle` | Obrigatório, sem espaços nas pontas, até 100 caracteres | RN-03 |
| `Level` | Enum `JUNIOR`, `PLENO`, `SENIOR` | RN-04 |

### Employee

| Elemento | Regra | PRD |
|---|---|---|
| `EmployeeId` | UUID gerado no domínio | |
| `EmployeeName` | Obrigatório, sem espaços nas pontas, até 150 caracteres | RN-05 |
| `Email` | Obrigatório, formato válido, até 254 caracteres, normalizado para minúsculas na criação | RN-06, P-05 |
| `departmentId`, `positionId` | Referências por id | RN-07 |
| `createdAt` | `Instant` recebido na criação; imutável | P-02 |
| `EmployeeStatus` | Enum `ACTIVE`, `INACTIVE` | RN-08 |

Comportamento:

- `Employee.create(...)` cria com status `ACTIVE` (P-01) e registra um `EmployeeCreatedEvent` (ADR-0006).
- `employee.inactivate(Instant now)`: se o status é `ACTIVE`, muda para `INACTIVE` e registra um `EmployeeStatusChangedEvent` com o status anterior e o novo. Se já é `INACTIVE`, não faz nada e não registra evento (RN-09, RN-11, RN-16).
- `employee.pullDomainEvents()` devolve os eventos registrados e esvazia a lista.

O domínio não lê o relógio: o instante atual chega por parâmetro, vindo de um `java.time.Clock` na aplicação.

### Eventos de domínio

| Evento | Quando | Conteúdo |
|---|---|---|
| `EmployeeCreatedEvent` | Criação | `eventId` (UUID), `occurredAt` e o snapshot do colaborador |
| `EmployeeStatusChangedEvent` | Inativação de um colaborador ativo | `eventId`, `occurredAt`, snapshot do colaborador, `previousStatus` e `newStatus` |

O snapshot tem id, nome, e-mail, `departmentId`, `positionId`, status e `createdAt` (ADR-0008, ADR-0009).

### Serviços de domínio e unicidade (ADR-0007)

- `DepartmentUniquenessService` rejeita nome já usado (ignorando maiúsculas) e centro de custo já usado, consultando `DepartmentRepository`.
- `EmployeeEmailUniquenessService` rejeita e-mail já usado por qualquer colaborador, consultando `EmployeeRepository`.
- O banco tem constraint única nas mesmas colunas. Uma violação de constraint que escape da checagem (concorrência) é traduzida para o mesmo erro de negócio.

### Exceções e códigos de erro (ADR-0015, ADR-0022)

As exceções de domínio estendem a classe selada `DomainException` e representam violações de invariantes. A aplicação as traduz em `ApplicationException` com um `ErrorCode`; a camada `interfaces` só conhece a `ApplicationException`.

| Origem | Causa | `ErrorCode` | Categoria | HTTP |
|---|---|---|---|---|
| `InvalidDomainValueException` (domínio) | Value object inválido | `VALIDATION_ERROR` | `INVALID` | 400 |
| `DuplicateDepartmentNameException` (domínio) | Nome de departamento já usado | `DUPLICATE_DEPARTMENT_NAME` | `CONFLICT` | 409 |
| `DuplicateCostCenterCodeException` (domínio) | Centro de custo já usado | `DUPLICATE_COST_CENTER_CODE` | `CONFLICT` | 409 |
| `DuplicateEmailException` (domínio) | E-mail já usado | `DUPLICATE_EMAIL` | `CONFLICT` | 409 |
| Caso de uso | Departamento informado não existe | `REFERENCED_DEPARTMENT_NOT_FOUND` | `UNPROCESSABLE` | 422 |
| Caso de uso | Cargo informado não existe | `REFERENCED_POSITION_NOT_FOUND` | `UNPROCESSABLE` | 422 |
| Caso de uso | Colaborador da rota não existe | `EMPLOYEE_NOT_FOUND` | `NOT_FOUND` | 404 |

## 4. Paginação e ordenação (ADR-0016)

- Parâmetros `page` (começa em 0) e `size` (padrão 20). Um `size` acima de 100 é reduzido a 100 (CA-13). Valores negativos, ou `size` igual a 0, respondem 400.
- Ordenação fixa por nome, de A a Z, com desempate por id.
- Tipos de paginação próprios no domínio (`PageQuery`, `PageResult`), sem depender do Spring Data.

## 5. Casos de uso

Implementados em `application`, com `@Transactional` (ADR-0003). Recebem comandos ou consultas e devolvem DTOs da aplicação.

| Caso de uso | Entrada | Saída | Regras |
|---|---|---|---|
| `CreateDepartmentUseCase` | nome, centro de custo | `DepartmentView` | RN-01, RN-02 |
| `CreatePositionUseCase` | título, nível | `PositionView` | RN-03, RN-04 |
| `CreateEmployeeUseCase` | nome, e-mail, `departmentId`, `positionId` | `EmployeeView` | RN-05 a RN-07, RN-15 |
| `ListEmployeesUseCase` | status opcional, página | `PageView<EmployeeView>` | RN-12, RN-13 |
| `SearchEmployeesByDepartmentUseCase` | nome do departamento, status opcional, página | `PageView<EmployeeView>` | RN-14, P-07 |
| `InactivateEmployeeUseCase` | id | nada | RN-09 a RN-11, RN-16 |
| `RecordEmployeeEventUseCase` | envelope do evento | nada | RN-17 |
| `LogEmployeeEventUseCase` | envelope do evento | nada | RN-17 |

`CreateEmployeeUseCase` e `InactivateEmployeeUseCase` salvam o agregado e gravam os eventos no Outbox (`DomainEventOutbox`) na mesma transação (ADR-0010).

`SearchEmployeesByDepartmentUseCase` procura o departamento pelo nome, ignorando maiúsculas. Se não encontra, devolve uma página vazia, sem erro (P-07).

## 6. API REST

Prefixo `/api/v1` (ADR-0014). Swagger UI em `/swagger-ui.html`; especificação em `/v3/api-docs`.

| Método e rota | Corpo ou parâmetros | Sucesso | Erros |
|---|---|---|---|
| `POST /api/v1/departments` | `{ "name", "costCenterCode" }` | 201, `Location` e o departamento | 400, 409 |
| `POST /api/v1/positions` | `{ "title", "level" }` | 201, `Location` e o cargo | 400 |
| `POST /api/v1/employees` | `{ "name", "email", "departmentId", "positionId" }` | 201, `Location` e o colaborador | 400, 409, 422 |
| `GET /api/v1/employees` | `status`, `page`, `size` | 200 e uma página | 400 |
| `GET /api/v1/employees/search` | `department` (obrigatório), `status`, `page`, `size` | 200 e uma página | 400 |
| `DELETE /api/v1/employees/{id}` | | 204 | 400 (id inválido), 404 |

Representações:

- **Colaborador:** `id`, `name`, `email`, `departmentId`, `positionId`, `status` (`ACTIVE` ou `INACTIVE`), `createdAt` (ISO-8601, UTC).
- **Departamento:** `id`, `name`, `costCenterCode`.
- **Cargo:** `id`, `title`, `level` (`JUNIOR`, `PLENO` ou `SENIOR`).
- **Página:** `content`, `page`, `size`, `totalElements`, `totalPages`.

### Erros (ADR-0015)

Todas as respostas de erro usam Problem Details (RFC 9457), com `Content-Type: application/problem+json`:

```json
{
  "type": "/problems/duplicate-email",
  "title": "E-mail já cadastrado",
  "status": 409,
  "detail": "Já existe um colaborador com este e-mail.",
  "instance": "/api/v1/employees"
}
```

Erros de validação de entrada (400) acrescentam `errors`, uma lista de `{ "field", "message" }`. Nenhuma resposta de erro repete o e-mail ou o nome enviados. O `type` é derivado do `ErrorCode` (seção 3): `DUPLICATE_EMAIL` vira `/problems/duplicate-email`.

| `type` | Status |
|---|---|
| `/problems/validation-error` | 400 |
| `/problems/duplicate-department-name`, `/problems/duplicate-cost-center-code`, `/problems/duplicate-email` | 409 |
| `/problems/referenced-department-not-found`, `/problems/referenced-position-not-found` | 422 |
| `/problems/employee-not-found` | 404 |

## 7. Eventos e mensageria

### Envelope (ADR-0008)

Toda mensagem publicada, e toda linha do histórico, usa este envelope em JSON:

```json
{
  "eventId": "0b9f…",
  "eventType": "EmployeeStatusChanged",
  "eventVersion": 1,
  "occurredAt": "2026-12-09T12:00:00Z",
  "aggregateId": "5c1e…",
  "payload": {
    "employeeId": "5c1e…",
    "name": "Pessoa Fictícia",
    "email": "pessoa.ficticia@example.com",
    "departmentId": "…",
    "positionId": "…",
    "status": "INACTIVE",
    "createdAt": "2026-12-01T09:00:00Z",
    "previousStatus": "ACTIVE",
    "newStatus": "INACTIVE"
  }
}
```

`previousStatus` e `newStatus` só existem em `EmployeeStatusChanged`.

### Tópicos e chave (ADR-0008)

| Evento | Tópico | Chave |
|---|---|---|
| `EmployeeCreated` | `employee.created` | `employeeId` |
| `EmployeeStatusChanged` | `employee.status-changed` | `employeeId` |

Headers: `eventId` e `eventType`. A ordem é garantida por colaborador dentro de cada tópico, não entre os dois tópicos; o histórico registra `occurredAt` para reconstruir a sequência.

### Outbox (ADR-0010)

1. O caso de uso grava o agregado e os eventos na tabela `outbox_events` na mesma transação.
2. Um relay agendado (`@Scheduled`, intervalo `app.outbox.poll-interval`, padrão 1 s) lê até `app.outbox.batch-size` eventos pendentes (padrão 100), em ordem de `occurred_at`.
3. Para cada evento, publica pela porta `EventPublisher` e espera a confirmação. Com sucesso, preenche `published_at`. Com falha, incrementa `attempts`, guarda `last_error` e encerra o lote, para não publicar fora de ordem.
4. A entrega é "pelo menos uma vez": uma queda entre publicar e marcar o evento faz ele ser publicado de novo. Os consumidores são idempotentes (ADR-0011).

### Consumidores (ADR-0009, ADR-0011)

Dois consumidores, cada um no seu consumer group e assinando os dois tópicos:

| Consumidor | Group | Faz |
|---|---|---|
| Log | `people-management-service.employee-log` | Registra `eventId`, `eventType`, `employeeId` e os status. Nunca nome nem e-mail. |
| Histórico | `people-management-service.employee-history` | Insere o envelope em `employee_events`. Um `eventId` já existente é ignorado. |

Os consumidores ficam em `interfaces.messaging` e chamam `LogEmployeeEventUseCase` e `RecordEmployeeEventUseCase`.

### Perfil `standalone` (ADR-0012)

Mesmo fluxo, com H2 em memória no lugar do PostgreSQL e Spring Events no lugar do Kafka. O relay do Outbox publica pelo adaptador de Spring Events, e os consumidores são `@EventListener` assíncronos que chamam os mesmos casos de uso.

## 8. Persistência (ADR-0004, ADR-0013)

Entidades JPA em `infrastructure.persistence`, convertidas de e para o domínio por mappers escritos à mão. O schema roda igual em PostgreSQL e H2: uma única sequência de migrations, com `uuid`, `timestamp with time zone` e `text` para JSON.

| Tabela | Colunas | Restrições |
|---|---|---|
| `departments` | `id`, `name`, `normalized_name`, `cost_center_code`, `created_at` | PK `id`; únicos `normalized_name` e `cost_center_code` |
| `positions` | `id`, `title`, `level`, `created_at` | PK `id`; `level` em (`JUNIOR`, `PLENO`, `SENIOR`) |
| `employees` | `id`, `name`, `email`, `department_id`, `position_id`, `status`, `created_at` | PK `id`; único `email`; FKs para `departments` e `positions`; `status` em (`ACTIVE`, `INACTIVE`); índices em `department_id` e em `(name, id)` |
| `outbox_events` | `event_id`, `aggregate_id`, `event_type`, `topic`, `payload`, `occurred_at`, `published_at`, `attempts`, `last_error` | PK `event_id`; índice em `(published_at, occurred_at)` |
| `employee_events` | `event_id`, `employee_id`, `event_type`, `occurred_at`, `payload`, `recorded_at` | PK `event_id`, que garante a deduplicação; índice em `employee_id` |

`normalized_name` guarda o nome do departamento em minúsculas e sustenta a unicidade que ignora maiúsculas nos dois bancos. Cada migration entra no PR da funcionalidade que a usa.

## 9. Perfis e execução

| Perfil | Banco | Mensageria | Uso |
|---|---|---|---|
| padrão | PostgreSQL | Kafka | `docker compose up` ou serviços locais |
| `standalone` | H2 em memória | Spring Events | Rodar sem nenhum container |

O `docker-compose.yml` sobe PostgreSQL e Kafka (um broker em modo KRaft). A aplicação roda dentro ou fora do Compose.

## 10. Observabilidade (PR 12)

- Actuator com `health` e `info`.
- Logs estruturados em JSON pelo suporte nativo do Spring Boot.
- Nenhum log contém nome, e-mail ou outro dado pessoal (ADR-0009).

## 11. Testes e salvaguardas (ADR-0018, ADR-0019)

| Tipo | Ferramentas | Tarefa Gradle |
|---|---|---|
| Unitário: domínio e casos de uso | JUnit 5, AssertJ, Mockito para as portas | `test` |
| Arquitetura | ArchUnit, com as regras da seção 2 | `test` |
| Integração: persistência, API, Outbox | Testcontainers PostgreSQL, `@SpringBootTest` | `integrationTest` |
| Integração: Kafka | Testcontainers Kafka; publicação, consumo e entrega duplicada | `integrationTest` |
| Perfil `standalone` | `@SpringBootTest` com H2 e Spring Events | `integrationTest` |

- Testes de integração são marcados com `@Tag("integration")`. `check` roda `test`, `integrationTest`, JaCoCo e Spotless.
- JaCoCo exige 80% de cobertura de linhas no total, sem contar a classe `main` e as classes de configuração.
- O hook de fim de tarefa do agente roda `./gradlew test` (unitários e ArchUnit). Os testes de integração rodam no CI.
- O CI (GitHub Actions) roda `./gradlew check` em todo PR e é check obrigatório para o merge na `main`.
- Cada teste que cobre um critério de aceite cita o id no `@DisplayName`, como `"CA-08: cria colaborador ativo e gera evento"`.

### Rastreabilidade dos critérios de aceite

| Critérios | Onde são testados |
|---|---|
| CA-01 a CA-07 | Unitários de domínio e caso de uso; integração da API |
| CA-08 a CA-11 | Unitários de domínio e caso de uso; integração da API e do Outbox |
| CA-12 a CA-16 | Integração da persistência e da API |
| CA-17 a CA-19 | Unitários de domínio; integração da API e do Outbox |
| CA-20 e CA-21 | Integração do Kafka e do perfil `standalone` |

## 12. Fora desta spec

- A estrutura do kit de skills e a configuração do agente são detalhadas nos PRs 5 e 6 (ADR-0021).
- Reativação de colaborador: evolução prevista no PRD.

## 13. Premissas técnicas

Redigidas pelo agente e aceitas pelo autor no PR 3 (AI_USAGE, D35).

- **PT-01.** Tamanhos máximos: nome do colaborador 150, e-mail 254, nome do departamento 100, centro de custo 30, título do cargo 100.
- **PT-02.** Desempate da ordenação por nome usando o id.
- **PT-03.** `page` começa em 0; `size` igual a 0 ou valores negativos respondem 400.
- **PT-04.** O relay do Outbox roda em uma única instância da aplicação. Mais de uma instância exigiria travar as linhas lidas (`FOR UPDATE SKIP LOCKED`), registrado como evolução.
- **PT-05.** Intervalo do relay de 1 s e lotes de 100 eventos, configuráveis.
- **PT-06.** Tópicos com 3 partições e fator de replicação 1 no ambiente local, criados pela aplicação na inicialização.
- **PT-07.** Mockito como dublê das portas nos testes unitários de casos de uso.
- **PT-08.** Cobertura medida em linhas.
- **PT-09.** Id inválido na rota (não UUID) e valor de `status` fora de `ACTIVE` e `INACTIVE` respondem 400.
- **PT-10.** A unicidade do nome do departamento usa a coluna `normalized_name`, porque uma coluna normalizada funciona igual nos dois bancos, sem depender de índice sobre expressão como `lower(name)`.
