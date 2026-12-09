# ADR-0023: Pacotes organizados por tipo dentro de cada camada

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

A spec definia as quatro camadas, mas não a organização das classes dentro delas. As opções eram agrupar por agregado (por exemplo, `domain.department`) ou por tipo de classe (por exemplo, `domain.model`, `domain.exception`). A decisão foi tomada no PR 6, porque as skills dizem onde cada arquivo deve ser criado.

## Decisão

Dentro de cada camada, os pacotes agrupam as classes por tipo:

| Camada | Pacotes |
|---|---|
| `domain` | `model` (agregados, value objects, enums), `event`, `service`, `exception`, `port`, `shared` (tipos comuns, como `PageQuery` e `PageResult`) |
| `application` | `port.in` (interfaces dos casos de uso), `service` (implementações), `command` (comandos e consultas), `dto` (respostas), `exception` |
| `infrastructure` | `persistence.entity`, `persistence.repository`, `persistence.mapper`, `persistence.adapter`, `messaging`, `config` |
| `interfaces` | `rest.controller`, `rest.request`, `rest.response`, `rest.error`, `messaging` |

## Consequências

- Cada skill sabe exatamente em que pacote criar cada tipo de arquivo, e os scripts de validação procuram nos lugares certos.
- Com três agregados, os pacotes continuam pequenos. Com muitos agregados, as classes de um mesmo agregado ficam espalhadas; a evolução natural seria subpacotes por agregado dentro de cada tipo.
- A regra do ArchUnit sobre entidades JPA (`infrastructure.persistence..`) continua válida.

## Como testar

Disponível a partir do PR 7.

1. Depois de cada feature, liste os pacotes: `find src/main/java -type d`. Só aparecem os pacotes da tabela acima.
2. Rode o script de validação de cada skill usada. Eles procuram os arquivos nos pacotes desta tabela.
