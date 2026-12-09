# ADR-0003: Spring permitido na aplicação e casos de uso devolvendo DTOs

- **Status:** Aceito. Complementado pelo [ADR-0022](0022-excecoes-traduzidas-pela-aplicacao.md).
- **Data:** 09/12/2026

## Contexto

O enunciado proíbe framework apenas no domínio. Havia duas perguntas sobre a camada de aplicação: se ela pode usar Spring, ou se beans e transações seriam montados na infraestrutura; e se os casos de uso devolvem objetos do domínio ou DTOs da própria aplicação.

## Decisão

- A aplicação pode usar `@Service` e `@Transactional`. Nenhuma outra dependência de infraestrutura: nada de JPA, web ou Kafka.
- Casos de uso recebem comandos ou consultas e devolvem DTOs da aplicação (`EmployeeView`, `PageView` e outros). A camada `interfaces` nunca recebe objetos do domínio.

## Consequências

- A transação é declarada onde está a regra de consistência: salvar o agregado e gravar o Outbox juntos (ADR-0010).
- Controllers e consumidores ficam desacoplados do domínio; mudanças internas no modelo não vazam para a API.
- Há um mapeamento a mais, do domínio para o DTO.
- A aplicação fica acoplada ao Spring, o que o enunciado permite.

## Como testar

Disponível a partir do PR 10.

1. Rode `./gradlew test --tests "*ArchitectureTest*"`. As regras de que `application` não importa `jakarta.persistence`, `org.springframework.web` nem `org.springframework.kafka`, e de que `interfaces` não depende de `domain`, passam.
2. Rode o teste de integração que simula uma falha ao gravar no Outbox durante a criação de um colaborador. Confira que o colaborador também não foi salvo: a transação do caso de uso desfez tudo.
