# ADR-0022: Exceções de domínio traduzidas pela camada de aplicação

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

O ADR-0003 diz que a camada `interfaces` depende só de `application` e nunca recebe objetos do domínio. Mas o tratamento de erros da API, que fica em `interfaces`, precisa distinguir os erros de negócio para responder 400, 404, 409 ou 422 (ADR-0015). As opções eram a aplicação traduzir as exceções de domínio em exceções próprias, ou abrir uma exceção na regra para `interfaces` enxergar o pacote de exceções do domínio. A decisão foi tomada no PR 6, porque a skill `rest-adapter` precisa codificá-la.

## Decisão

- As exceções de domínio ficam em `domain.exception` e estendem uma classe selada (`sealed`) `DomainException`. Elas representam violações de invariantes: valor inválido e unicidade violada.
- A aplicação tem uma única exceção, `ApplicationException`, com um `ErrorCode`. Cada `ErrorCode` tem uma categoria: `INVALID`, `NOT_FOUND`, `CONFLICT` ou `UNPROCESSABLE`.
- O `DomainExceptionTranslator`, em `application.exception`, converte cada `DomainException` no `ErrorCode` correspondente, com um `switch` sobre a classe selada. Uma exceção de domínio nova sem tradução não compila.
- Os casos de uso capturam `DomainException` e lançam a `ApplicationException` traduzida.
- Erros de busca são lançados direto pela aplicação, sem passar pelo domínio: colaborador inexistente (`EMPLOYEE_NOT_FOUND`) e departamento ou cargo inexistente na criação de colaborador (`REFERENCED_DEPARTMENT_NOT_FOUND`, `REFERENCED_POSITION_NOT_FOUND`).
- O tratamento de erros em `interfaces` conhece só `ApplicationException`: a categoria define o status HTTP, e o código define o `type` do Problem Details (`/problems/<codigo-em-minusculas-com-hifens>`).
- Violações de constraint única que escapem da checagem do domínio, por concorrência, são traduzidas pelo adaptador de persistência na exceção de domínio correspondente. Para isso, o adaptador grava com `saveAndFlush`, dentro da transação do caso de uso.

## Consequências

- A regra "interfaces depende só de application" continua valendo sem exceção, e o ArchUnit não muda.
- Há uma camada a mais de mapeamento. Em troca, a API não fica presa aos nomes das exceções de domínio.
- Esquecer de traduzir uma exceção de domínio nova vira erro de compilação, não um 500 em produção.
- O ADR-0003 continua válido; este ADR o complementa.

## Como testar

Disponível a partir do PR 7.

1. Rode `./gradlew test --tests "*ArchitectureTest*"`. A regra "interfaces depende só de application" passa.
2. Confira que nenhuma classe de `interfaces` importa algo de `domain`: `grep -rn "peoplemanagement.domain" src/main/java/io/github/joubertoliveira/peoplemanagement/interfaces` não devolve nada.
3. Crie um departamento e tente criar outro com o mesmo nome. A resposta é 409 com `type` `/problems/duplicate-department-name`.
4. Acrescente uma subclasse nova de `DomainException` sem tratá-la no `DomainExceptionTranslator` e rode `./gradlew compileJava`. A compilação falha. Desfaça.
