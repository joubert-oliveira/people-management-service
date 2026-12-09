---
name: rest-adapter
description: Cria ou altera rotas REST (controller em /api/v1, DTOs de requisição e resposta com Bean Validation, documentação springdoc e respostas de erro em Problem Details), com teste do controller e teste de integração da rota. Use depois de application-use-case, para expor um caso de uso pela API.
allowed-tools: Bash("${CLAUDE_SKILL_DIR}/scripts/validate.sh" *)
---

# rest-adapter

Expõe na API as portas de entrada criadas pela `application-use-case`. Esta camada só conhece a aplicação: nunca importa nada do domínio (ADR-0003, ADR-0022).

## Antes de começar

1. Leia a rota na seção 6 do `docs/spec.md` e os critérios de aceite dela no `docs/prd.md`.
2. Leia os ADRs: 0003 (DTOs), 0014 (versionamento e springdoc), 0015 (Problem Details e códigos), 0016 (paginação), 0022 (tradução de exceções), 0023 (pacotes).
3. Veja o padrão em [examples.md](examples.md), com o agregado fictício `Team`.

## Onde cada arquivo fica

| Tipo | Pacote | Nome |
|---|---|---|
| Controller | `interfaces.rest.controller` | `XxxController` |
| Corpo da requisição | `interfaces.rest.request` | `CreateXxxRequest` |
| Corpo da resposta | `interfaces.rest.response` | `XxxResponse`, `PageResponse<T>` |
| Tratamento de erros | `interfaces.rest.error` | `ApiExceptionHandler`, `ProblemCatalog` |

## Passos

1. **Requisição.** `record` com as anotações de Bean Validation que refletem as regras da spec (`@NotBlank`, `@Size`, `@Email`, `@NotNull`) e um método `toCommand()`. A validação aqui é a primeira barreira; os value objects do domínio validam de novo.
2. **Resposta.** `record` com uma fábrica `from(XxxView)`. Mesmos nomes de campo da spec; datas em `Instant`.
3. **Controller.** `@RestController` com `@RequestMapping("/api/v1/<recurso>")`. Recebe pelo construtor a **porta de entrada** (`XxxUseCase`), nunca a implementação.
   - Criação: `@PostMapping`, `@Valid @RequestBody`, resposta 201 com `Location`.
   - Inativação: `@DeleteMapping("/{id}")`, resposta 204.
   - Listagens: `page`, `size` e filtros como `@RequestParam`, repassados à consulta; quem valida e limita a paginação é a aplicação (ADR-0016).
   - Anotações do springdoc: `@Tag` no controller; `@Operation` e `@ApiResponse` em cada método, listando os códigos de erro da spec.
4. **Erros.** O `ApiExceptionHandler` já trata `ApplicationException` pela categoria do `ErrorCode`. Para um `ErrorCode` novo, acrescente o título e o detalhe no `ProblemCatalog`; sem isso, o `switch` não compila. O detalhe vem do catálogo, nunca da mensagem da exceção nem do que foi enviado.
5. **Testes:**
   - do controller, com `MockMvcBuilders.standaloneSetup`, o use case como dublê do Mockito e o `ApiExceptionHandler`: sucesso, corpo inválido (400 com `errors`) e cada `ErrorCode` da rota;
   - de integração com `@Tag("integration")`, `@SpringBootTest(webEnvironment = RANDOM_PORT)` e `@Import(TestcontainersConfiguration.class)`, chamando a rota com `RestClient`: um teste por critério de aceite, com o id no `@DisplayName`.

## Validação

1. Rode `"${CLAUDE_SKILL_DIR}/scripts/validate.sh"` (ou com `--static-only` para pular o Gradle).
2. Rode `./gradlew integrationTest`.
3. Suba a aplicação e confira a rota no Swagger (`/swagger-ui.html`).
4. Percorra o [checklist.md](checklist.md).
5. Se a feature emite eventos, siga para a skill `messaging-adapter`.
