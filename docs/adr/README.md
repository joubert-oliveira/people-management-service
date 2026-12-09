# Architecture Decision Records

Registros das decisões técnicas do projeto, escritos no PR 3 a partir do PRD e antes de qualquer código de produção.

Formato: Nygard (status, contexto, decisão, consequências), mais uma seção **Como testar** com o passo a passo para verificar a decisão depois de implementada.

Cada decisão listada no `AI_USAGE.md` (seção 3) aponta para o ADR correspondente. Um ADR aceito não é editado: uma mudança de decisão gera um ADR novo, que substitui o anterior e é referenciado no campo Status do antigo.

| Nº | Decisão | Status |
|---|---|---|
| [ADR-0001](0001-arquitetura-hexagonal.md) | Arquitetura hexagonal em quatro camadas | Aceito |
| [ADR-0002](0002-localizacao-das-portas.md) | Portas de saída no domínio, portas de entrada na aplicação | Aceito |
| [ADR-0003](0003-fronteira-da-camada-de-aplicacao.md) | Spring permitido na aplicação e casos de uso devolvendo DTOs | Aceito, complementado pelo ADR-0022 |
| [ADR-0004](0004-persistencia-separada-do-dominio.md) | Entidades JPA separadas do domínio, com mapper manual | Aceito |
| [ADR-0005](0005-uuid-gerado-no-dominio.md) | Identificadores UUID gerados no domínio | Aceito |
| [ADR-0006](0006-eventos-registrados-pelo-agregado.md) | Eventos de domínio registrados pelo agregado | Aceito |
| [ADR-0007](0007-unicidade-com-servico-de-dominio.md) | Unicidade garantida por serviço de domínio e constraint no banco | Aceito |
| [ADR-0008](0008-kafka-topicos-chave-e-envelope.md) | Kafka com um tópico por evento, employeeId como chave e envelope próprio | Aceito |
| [ADR-0009](0009-dados-pessoais-em-eventos-e-logs.md) | Payload completo nos eventos e logs sem dados pessoais | Aceito |
| [ADR-0010](0010-outbox-com-polling.md) | Outbox transacional com relay por polling | Aceito |
| [ADR-0011](0011-consumidores-idempotentes-e-historico.md) | Consumidores idempotentes e histórico com tipo e payload | Aceito |
| [ADR-0012](0012-perfil-standalone.md) | Perfil standalone com H2 e Spring Events, mantendo o Outbox | Aceito |
| [ADR-0013](0013-banco-e-migrations.md) | PostgreSQL como padrão, Flyway e JSON guardado como texto | Aceito |
| [ADR-0014](0014-versionamento-e-documentacao-da-api.md) | Versionamento por URI e documentação com springdoc | Aceito |
| [ADR-0015](0015-erros-e-codigos-http.md) | Erros em Problem Details e códigos HTTP | Aceito |
| [ADR-0016](0016-paginacao-e-ordenacao.md) | Paginação com limite de 100 e ordenação por nome | Aceito |
| [ADR-0017](0017-stack.md) | Java 21, Spring Boot 4.2 e Gradle com Kotlin DSL | Aceito |
| [ADR-0018](0018-estrategia-de-testes.md) | Unitários rápidos para o agente, integração real no CI | Aceito |
| [ADR-0019](0019-salvaguardas-automaticas.md) | Salvaguardas automáticas no build e no CI | Aceito |
| [ADR-0020](0020-fluxo-de-trabalho-no-git.md) | Branches semânticas, Conventional Commits e merge commit | Aceito |
| [ADR-0021](0021-kit-de-skills-e-configuracao-do-agente.md) | Kit de skills por camada e configuração do agente | Aceito |
| [ADR-0022](0022-excecoes-traduzidas-pela-aplicacao.md) | Exceções de domínio traduzidas pela camada de aplicação | Aceito |
| [ADR-0023](0023-pacotes-por-tipo.md) | Pacotes organizados por tipo dentro de cada camada | Aceito |
