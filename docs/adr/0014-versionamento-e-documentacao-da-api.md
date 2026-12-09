# ADR-0014: Versionamento por URI e documentação com springdoc

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

Versionar a API é diferencial no enunciado, e as opções eram por URI, por header ou nenhum. O link para o Swagger é obrigatório no README; a documentação podia ser gerada a partir do código (springdoc) ou escrita antes como contrato OpenAPI.

## Decisão

- Todas as rotas sob `/api/v1`.
- A especificação OpenAPI é gerada pelo springdoc a partir dos controllers. Swagger UI em `/swagger-ui.html`.

## Consequências

- A versão fica visível na URL e é fácil de testar.
- A documentação nunca diverge do código.
- Uma mudança incompatível exige expor as rotas novas em `/api/v2` e manter as antigas.
- O contrato não é revisado antes do código; a spec cumpre esse papel.

## Como testar

Disponível a partir do PR 7.

1. Com a aplicação rodando, abra `http://localhost:8080/swagger-ui.html`. As seis rotas aparecem, todas sob `/api/v1`.
2. `curl -i http://localhost:8080/employees` responde 404; `curl -i http://localhost:8080/api/v1/employees` responde 200.
