---
name: application-use-case
description: Cria ou altera um caso de uso na camada de aplicação (porta de entrada, comando ou consulta, implementação transacional, DTO de resposta e tradução de exceções), com testes unitários. Use depois da skill domain-model e antes de persistence-adapter e rest-adapter.
allowed-tools: Bash("${CLAUDE_SKILL_DIR}/scripts/validate.sh" *)
---

# application-use-case

Segunda skill de uma feature. Usa o que a `domain-model` criou e define a porta de entrada que a `rest-adapter` e os consumidores de eventos chamam.

## Antes de começar

1. Leia o caso de uso na seção 5 do `docs/spec.md` e as regras do PRD que ele cobre.
2. Leia os ADRs: 0003 (Spring na aplicação e DTOs), 0006 (eventos), 0010 (Outbox), 0016 (paginação), 0022 (exceções), 0023 (pacotes).
3. Veja o padrão em [examples.md](examples.md), com o agregado fictício `Team`.

## Onde cada arquivo fica

Base: `src/main/java/io/github/joubertoliveira/peoplemanagement/application/`

| Tipo | Pacote | Nome |
|---|---|---|
| Porta de entrada | `application.port.in` | `CreateXxxUseCase` |
| Implementação | `application.service` | `CreateXxxService` |
| Entrada | `application.command` | `CreateXxxCommand`, `ListXxxQuery` |
| Saída | `application.dto` | `XxxView`, `PageView<T>` |
| Erros | `application.exception` | `ApplicationException`, `ErrorCode`, `DomainExceptionTranslator` |

## Passos

1. **Porta de entrada.** Uma interface por caso de uso, com um único método que recebe um comando ou consulta (`record`) e devolve um DTO (`record`) ou nada.
2. **DTO de resposta.** `record` com tipos simples (`UUID`, `String`, `Instant`) e uma fábrica `from(Agregado)`. Nunca devolva o agregado nem um value object para quem chama.
3. **Implementação.** Classe com `@Service`, dependências pelo construtor e `@Transactional` no método. A ordem dentro do método:
   1. converter o comando em value objects;
   2. buscar o que for preciso pelas portas; se não existir, lançar `ApplicationException` com o `ErrorCode` de busca (`XXX_NOT_FOUND` ou `REFERENCED_XXX_NOT_FOUND`);
   3. chamar o serviço de domínio e o comportamento do agregado, com o instante de `clock.instant()`;
   4. salvar pela porta;
   5. entregar os eventos ao `DomainEventOutbox`, tirados com `pullDomainEvents()` do **mesmo objeto** que foi operado, não do devolvido pelo `save`;
   6. devolver o DTO.
   Envolva tudo em `try { ... } catch (DomainException e) { throw DomainExceptionTranslator.translate(e); }`.
4. **Erros.** Para cada exceção de domínio nova, acrescente o caso no `switch` do `DomainExceptionTranslator` e o valor no `ErrorCode`, com a categoria certa (ADR-0022, spec seção 3). Sem isso, o código não compila.
5. **Relógio.** Use o `Clock` injetado. Nunca `Instant.now()` sem argumento.
6. **Consultas paginadas.** Converta página e tamanho em `PageQuery`, aplicando o limite de 100 (ADR-0016), e devolva `PageView` montado a partir do `PageResult`.
7. **Testes unitários** em `src/test/java/.../application/`, com Mockito para as portas e um `Clock.fixed(...)`. Cubra:
   - o caminho feliz, conferindo o que foi salvo e os eventos entregues ao Outbox;
   - cada erro de busca (`ApplicationException` com o código certo);
   - cada exceção de domínio traduzida;
   - que nada é salvo nem publicado quando há erro.
   Cite o CA no `@DisplayName`.

## Validação

1. Rode `"${CLAUDE_SKILL_DIR}/scripts/validate.sh"` (ou com `--static-only` para pular o Gradle).
2. Percorra o [checklist.md](checklist.md).
3. Siga para a skill `persistence-adapter`.
