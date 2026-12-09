# ADR-0018: Unitários rápidos para o agente, integração real no CI

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

O enunciado pede testes unitários com alta cobertura no domínio e na aplicação, testes de integração com banco real (Testcontainers recomendado) e testes de publicação e consumo de eventos. O agente roda testes ao fim de cada tarefa, e testes com containers deixariam esse ciclo lento.

## Decisão

- Unitários com JUnit 5, AssertJ e Mockito como dublê das portas, na tarefa `test`.
- Integração com Testcontainers (PostgreSQL e Kafka) e um teste do perfil `standalone`, marcados com `@Tag("integration")`, na tarefa `integrationTest`.
- `check` roda as duas tarefas. O hook de fim de tarefa do agente roda só `test` (unitários e ArchUnit).
- Cada teste que cobre um critério de aceite cita o id no `@DisplayName`.

## Consequências

- O agente recebe retorno em segundos; os testes com containers rodam no CI e sob demanda.
- Os testes de integração exigem Docker na máquina.
- Mockito pode esconder erros de integração entre camadas; por isso os fluxos críticos também têm teste de integração.

## Como testar

Disponível a partir do PR 4.

1. Com o Docker desligado, rode `./gradlew test`. Passa sem tentar subir containers.
2. Com o Docker ligado, rode `./gradlew integrationTest`. Os containers de PostgreSQL e Kafka sobem e os testes passam.
3. Confira que os 21 critérios de aceite estão cobertos: `grep -rhoE "CA-[0-9]{2}" src/test | sort -u | wc -l` devolve 21 (a partir do PR 11).
