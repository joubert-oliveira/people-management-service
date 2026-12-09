---
name: domain-model
description: Cria ou altera o modelo de domínio de um agregado (entidade raiz, value objects, eventos de domínio, serviço de domínio, exceções e porta de saída) sem nenhum framework, com testes unitários. Use ao começar uma feature nova ou ao mudar uma regra de negócio, antes de casos de uso, persistência e REST.
allowed-tools: Bash("${CLAUDE_SKILL_DIR}/scripts/validate.sh" *)
---

# domain-model

Primeira skill de uma feature. O que ela produz é consumido por `application-use-case`, `persistence-adapter` e `messaging-adapter`.

## Antes de começar

1. Leia as regras do agregado no `docs/prd.md` (RN-xx) e na seção 3 do `docs/spec.md`.
2. Leia os ADRs: 0001 (camadas), 0002 (portas), 0005 (UUID), 0006 (eventos), 0007 (unicidade), 0022 (exceções), 0023 (pacotes).
3. Veja o padrão em [examples.md](examples.md). O agregado `Team` dos exemplos é fictício: copie a forma, não o conteúdo.

## Onde cada arquivo fica

Base: `src/main/java/io/github/joubertoliveira/peoplemanagement/domain/`

| Tipo | Pacote |
|---|---|
| Agregado, value objects, enums | `domain.model` |
| Eventos de domínio e snapshot | `domain.event` |
| Serviço de domínio | `domain.service` |
| Exceções de domínio | `domain.exception` |
| Porta de saída (repositório) | `domain.port` |
| Tipos comuns (`AggregateRoot`, `PageQuery`, `PageResult`) | `domain.shared` |

Se um tipo comum ainda não existe (por exemplo, `AggregateRoot`, `DomainEvent`, `DomainException`), crie-o na primeira feature, conforme os exemplos.

## Passos

1. **Value objects.** Um `record` por conceito com regra: id (`XxxId` com `UUID`), nomes, e-mail, códigos. Valide no construtor compacto e lance `InvalidDomainValueException(campo, mensagem)`. Normalize ali (por exemplo, `strip()`, e-mail em minúsculas). A mensagem nunca repete o valor recebido.
2. **Agregado.** Classe `final` que estende `AggregateRoot`.
   - Construtor privado; fábrica `create(..., Instant now)` que gera o id com `XxxId.newId()` e registra o evento de criação.
   - Fábrica `restore(...)` para a persistência reconstruir o objeto, sem registrar eventos.
   - Comportamento em métodos com nome de negócio (`inactivate`, `archive`). Nada de setters.
   - Só registra evento quando o estado de fato muda. Repetir uma operação que não muda nada não gera evento.
   - O instante atual chega por parâmetro. O domínio nunca chama `Instant.now()`.
3. **Eventos.** Um `record` por evento, implementando `DomainEvent`, com `eventId` (UUID gerado na criação do evento), `occurredAt` e um snapshot do agregado. Eventos de mudança de status levam o status anterior e o novo. Cada evento novo entra na lista `permits` da interface selada `DomainEvent`; avise que a skill `messaging-adapter` precisa mapeá-lo a um tópico.
4. **Porta de saída.** Interface em `domain.port` com só o que os casos de uso precisam: `save`, `findById`, consultas de existência para unicidade, consultas paginadas com `PageQuery` e `PageResult`. Nenhum tipo do Spring.
5. **Unicidade.** Serviço em `domain.service` que recebe a porta pelo construtor e lança a exceção de domínio de duplicidade. Sem anotação: o bean é declarado em `infrastructure.config`.
6. **Exceções.** Cada exceção nova estende `DomainException` e entra na lista `permits` da classe selada. Avise que o `DomainExceptionTranslator` da aplicação precisa do caso novo (skill `application-use-case`); sem ele, o código não compila.
7. **Testes unitários** em `src/test/java/.../domain/`, sem Spring e sem `@Tag("integration")`. Cubra:
   - cada value object: valor válido, vazio, longo demais, normalização;
   - criação do agregado e o evento registrado;
   - cada comportamento: com mudança (evento registrado) e sem mudança (nenhum evento);
   - o serviço de unicidade, com a porta substituída por um dublê.
   Cite o critério de aceite no `@DisplayName` quando houver: `"CA-17: inativar colaborador ativo gera evento de mudança de status"`.

## Validação

1. Rode `"${CLAUDE_SKILL_DIR}/scripts/validate.sh"`. Ele procura padrões proibidos no domínio e roda o `ArchitectureTest`. Use `--static-only` para pular o Gradle.
2. Percorra o [checklist.md](checklist.md) e corrija o que faltar.
3. Siga para a skill `application-use-case`.
