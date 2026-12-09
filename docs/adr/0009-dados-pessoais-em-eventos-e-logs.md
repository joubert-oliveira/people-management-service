# ADR-0009: Payload completo nos eventos e logs sem dados pessoais

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

O serviço é de um banco, e o enunciado pede atenção a quais dados circulam. Os eventos vão para o Kafka e para a tabela de histórico; os logs costumam ir para ferramentas com acesso mais amplo que o banco. As opções para o payload eram o snapshot completo do colaborador ou só ids e status; para os logs, só ids, tipo e status, ou o payload completo.

## Decisão

- O payload dos eventos carrega o snapshot completo: id, nome, e-mail, departamento, cargo, status e data de criação.
- Os logs dos consumidores registram só `eventId`, `eventType`, `employeeId` e os status. Nunca nome nem e-mail.
- Respostas de erro não repetem nome nem e-mail enviados (ADR-0015).

## Consequências

- Consumidores futuros não precisam chamar a API para entender o evento, e o histórico se explica sozinho.
- Há dados pessoais no Kafka e na tabela de histórico. O acesso ao broker e ao banco precisa ser restrito, o que está fora do escopo do teste e fica registrado.
- Retenção e anonimização desses dados ficam como evolução.

## Como testar

Disponível a partir do PR 11.

1. Crie um colaborador com um e-mail fictício, como `pessoa.teste@example.com`.
2. Procure esse e-mail no log da aplicação. Ele não aparece; as linhas do consumidor de log trazem só ids, tipo e status.
3. Rode `./gradlew integrationTest --tests "*EventLog*"`. O teste captura o log do consumidor e confere que não há nome nem e-mail.
4. Consulte a linha do evento em `employee_events`. O `payload` contém nome e e-mail.
