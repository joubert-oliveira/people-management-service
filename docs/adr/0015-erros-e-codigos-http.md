# ADR-0015: Erros em Problem Details e códigos HTTP

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

O Spring tem suporte nativo a Problem Details (RFC 9457). Faltava decidir os códigos: para unicidade violada, 409 ou 422; para colaborador criado com departamento ou cargo inexistente, 422, 404 ou 400. Os códigos do DELETE (204 e 404) já foram decididos no PRD.

## Decisão

- Todas as respostas de erro em Problem Details, com `type` no formato `/problems/<nome-do-erro>`.
- 400 para entrada inválida, com a lista `errors` de campos; 404 para colaborador inexistente na rota; 409 para unicidade violada; 422 para departamento ou cargo inexistente informado no corpo.
- Um `@RestControllerAdvice` em `interfaces` traduz as exceções.
- Nenhuma resposta de erro repete nome ou e-mail enviados.

## Consequências

- Formato padrão, que clientes e ferramentas já entendem.
- O 404 fica reservado para o recurso da rota; o 422 indica uma referência inválida dentro de um pedido bem formado.
- Para distinguir os três tipos de 409, o cliente precisa ler o `type`.

## Como testar

Disponível a partir do PR 7.

1. Envie `POST /api/v1/positions` com `{"title": "Analista", "level": "GERENTE"}`. Resposta 400, `Content-Type: application/problem+json` e um item em `errors` para o campo `level` (CA-06).
2. Envie `POST /api/v1/employees` com um `departmentId` que não existe. Resposta 422 com `type` `/problems/referenced-department-not-found` (CA-10).
3. Envie `DELETE /api/v1/employees/{id}` com um UUID que não existe. Resposta 404 com `type` `/problems/employee-not-found` (CA-19).
4. Repita os passos de unicidade do ADR-0007 e confira as respostas 409.
5. Em nenhum corpo de erro aparece o e-mail ou o nome enviados.
