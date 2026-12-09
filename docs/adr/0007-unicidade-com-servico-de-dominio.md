# ADR-0007: Unicidade garantida por serviço de domínio e constraint no banco

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

O PRD exige e-mail único (ignorando maiúsculas), nome de departamento único (ignorando maiúsculas) e centro de custo único. As opções eram checar no caso de uso com constraint no banco, só a constraint, ou um serviço de domínio com constraint.

## Decisão

- `DepartmentUniquenessService` e `EmployeeEmailUniquenessService`, no domínio, consultam as portas de saída e lançam exceções de domínio.
- Constraints únicas no banco como segunda linha de defesa: `email` (armazenado em minúsculas), `normalized_name` e `cost_center_code`.
- Uma violação de constraint que escape da checagem, por concorrência, é traduzida para a mesma exceção de negócio e responde 409.

## Consequências

- A regra fica visível e testável no domínio.
- Duas criações simultâneas não geram duplicata, por causa da constraint.
- Cada criação faz uma consulta a mais, e traduzir a violação de constraint exige identificá-la pelo nome.

## Como testar

Disponível a partir do PR 7 (departamento) e PR 10 (e-mail).

1. Crie o departamento `{"name": "RH", "costCenterCode": "CC-100"}`. Resposta 201.
2. Crie `{"name": "rh", "costCenterCode": "CC-200"}`. Resposta 409 com `type` `/problems/duplicate-department-name` (CA-02).
3. Crie `{"name": "Financeiro", "costCenterCode": "CC-100"}`. Resposta 409 com `type` `/problems/duplicate-cost-center-code` (CA-03).
4. Crie um colaborador com o e-mail `ana.teste@example.com`. Depois, outro com `Ana.Teste@EXAMPLE.com`. A segunda criação responde 409 com `type` `/problems/duplicate-email` (CA-09).
5. Rode o teste de integração de criação concorrente com o mesmo e-mail. Uma chamada recebe 201, a outra 409, e nenhuma recebe 500.
