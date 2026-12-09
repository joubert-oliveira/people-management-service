# ADR-0001: Arquitetura hexagonal em quatro camadas

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

O enunciado exige DDD, arquitetura Clean ou Hexagonal, as camadas `domain`, `application`, `infrastructure` e `interfaces`, e um domínio sem dependência de framework. As opções eram Clean Architecture ou Hexagonal.

## Decisão

- Arquitetura hexagonal (portas e adaptadores), no pacote base `io.github.joubertoliveira.peoplemanagement`.
- As quatro camadas exigidas ficam assim: `domain` é o núcleo; `application` tem os casos de uso e as portas de entrada; `infrastructure` tem os adaptadores de saída (banco, Outbox, mensageria); `interfaces` tem os adaptadores de entrada (REST e consumidores de eventos).
- As regras de dependência entre as camadas estão na seção 2 da spec e são verificadas por ArchUnit (ADR-0019).

## Consequências

- O domínio é testado sem subir o Spring.
- Trocar um adaptador, como Kafka por Spring Events no perfil `standalone`, não mexe no núcleo.
- Há mais classes e mapeamentos: DTOs da aplicação, entidades JPA e mappers.

## Como testar

Disponível a partir do PR 4.

1. Rode `./gradlew test --tests "*ArchitectureTest*"`. Os testes passam.
2. Numa classe de `domain`, acrescente `import org.springframework.stereotype.Component;` e rode o comando de novo. O teste falha e aponta a classe.
3. Desfaça a alteração.
4. Numa classe de `interfaces`, importe uma classe de `domain` e rode de novo. O teste falha.
5. Desfaça a alteração.
