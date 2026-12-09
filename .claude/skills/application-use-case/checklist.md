# Checklist: application-use-case

- [ ] Uma interface por caso de uso em `application.port.in`, com um único método.
- [ ] Entrada e saída são `record`s em `application.command` e `application.dto`; nenhum agregado ou value object sai da aplicação (ADR-0003).
- [ ] A implementação em `application.service` tem `@Service`, recebe as dependências pelo construtor e tem `@Transactional` no método.
- [ ] A aplicação não importa JPA, web, Kafka nem Spring Data, nem nada de `infrastructure` ou `interfaces`.
- [ ] O instante vem do `Clock` injetado; não há `Instant.now()` sem argumento.
- [ ] Erros de busca viram `ApplicationException` com o `ErrorCode` da spec, seção 3.
- [ ] `DomainException` é capturada e traduzida pelo `DomainExceptionTranslator`; cada exceção de domínio nova tem o seu caso no `switch` e o seu `ErrorCode` (ADR-0022).
- [ ] Os eventos vão para o `DomainEventOutbox` na mesma transação do `save`, tirados do objeto que foi operado (ADR-0010).
- [ ] Consultas paginadas aplicam o limite de 100 e devolvem `PageView` (ADR-0016).
- [ ] Os testes unitários cobrem o caminho feliz, cada erro de busca, cada exceção traduzida e a ausência de gravação quando há erro.
- [ ] Os testes usam Mockito para as portas, `Clock.fixed(...)` e só dados fictícios, e citam o CA no `@DisplayName`.
- [ ] `scripts/validate.sh` passa.
