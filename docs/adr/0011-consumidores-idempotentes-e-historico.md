# ADR-0011: Consumidores idempotentes e histórico com tipo e payload

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

Com o Outbox, a entrega é pelo menos uma vez, então um evento pode chegar duas vezes. O enunciado cita a tabela de histórico `employee_events` como exemplo, sem definir colunas. As opções eram deduplicar pelo id do evento ou aceitar duplicatas; e guardar o evento como tipo mais payload, ou em colunas específicas.

## Decisão

- O consumidor de histórico grava o envelope em `employee_events`, com `event_id` como chave primária. Um evento cujo id já existe é ignorado.
- Colunas: `event_id`, `employee_id`, `event_type`, `occurred_at`, `payload` (JSON em texto) e `recorded_at`.
- O consumidor de log e o de histórico usam consumer groups próprios e assinam os dois tópicos.

## Consequências

- Reprocessar mensagens é seguro.
- Um tipo novo de evento não exige migration.
- Consultar um campo do payload exige ler o JSON.

## Como testar

Disponível a partir do PR 11.

1. Rode `./gradlew integrationTest --tests "*EmployeeHistory*"`. O teste publica o mesmo envelope duas vezes e confere uma única linha em `employee_events` (CA-21).
2. Crie e inative um colaborador. A tabela `employee_events` tem duas linhas para ele, `EmployeeCreated` e `EmployeeStatusChanged`, e o log tem duas linhas do consumidor de log (CA-20).
