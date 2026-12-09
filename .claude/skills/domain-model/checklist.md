# Checklist: domain-model

- [ ] Nenhum import de framework no domínio: Spring, Jakarta, Hibernate, Jackson, Lombok (ADR-0001).
- [ ] O agregado é `final`, estende `AggregateRoot`, tem construtor privado e as fábricas `create` e `restore`.
- [ ] Não há setters públicos; o estado muda só por métodos de negócio.
- [ ] O id é um value object com `UUID` gerado no domínio (`XxxId.newId()`) (ADR-0005).
- [ ] O domínio não lê o relógio: nenhum `Instant.now()`, `LocalDateTime.now()` ou `Clock`.
- [ ] Cada value object valida no construtor e lança `InvalidDomainValueException` com o nome do campo e uma mensagem que não repete o valor.
- [ ] Os limites de tamanho são os da spec (premissa PT-01).
- [ ] O evento de criação é registrado em `create`; eventos de mudança só quando o estado muda (ADR-0006, PRD RN-16).
- [ ] Cada evento tem `eventId`, `occurredAt` e snapshot; eventos de status levam o anterior e o novo.
- [ ] Cada evento novo está na lista `permits` de `DomainEvent`.
- [ ] A porta de saída em `domain.port` não usa tipos do Spring; a paginação usa `PageQuery` e `PageResult`.
- [ ] A unicidade é checada por um serviço de domínio que recebe a porta pelo construtor (ADR-0007).
- [ ] Cada exceção nova estende `DomainException` e está na lista `permits` (ADR-0022).
- [ ] Há teste unitário para cada value object, cada comportamento do agregado (com e sem mudança) e o serviço de unicidade.
- [ ] Os testes usam só dados fictícios e citam o CA no `@DisplayName` quando cobrem um critério de aceite.
- [ ] `scripts/validate.sh` passa.
