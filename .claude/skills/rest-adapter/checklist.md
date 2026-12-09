# Checklist: rest-adapter

- [ ] O controller está em `interfaces.rest.controller`, com `@RequestMapping` começando em `/api/v1` (ADR-0014).
- [ ] O controller recebe a porta de entrada (`XxxUseCase`), não a classe de serviço.
- [ ] Nenhuma classe de `interfaces` importa algo de `domain` (ADR-0003, ADR-0022).
- [ ] Todo `@RequestBody` tem `@Valid`, e a requisição tem as validações da spec.
- [ ] Requisição e resposta são `record`s com os nomes de campo da spec.
- [ ] Criação responde 201 com `Location`; inativação responde 204; listagens respondem com `PageResponse`.
- [ ] Todo `ErrorCode` usado pela rota tem título e detalhe no `ProblemCatalog`; o detalhe não repete nada do que foi enviado (ADR-0009, ADR-0015).
- [ ] Erros de JSON malformado, enum inválido e UUID inválido respondem 400 (PT-09).
- [ ] O controller tem `@Tag`, e cada método tem `@Operation` e `@ApiResponse` com os códigos de erro.
- [ ] Há teste do controller com `standaloneSetup` e teste de integração com um caso por critério de aceite, com o CA no `@DisplayName`.
- [ ] A rota aparece no Swagger.
- [ ] `scripts/validate.sh` e `./gradlew integrationTest` passam.
