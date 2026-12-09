# ADR-0016: Paginação com limite de 100 e ordenação por nome

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

O PRD define 20 itens por página por padrão, máximo de 100 e ordem por nome (RN-12 a RN-14). O critério CA-13 deixou para a spec o que fazer com um pedido acima de 100: reduzir ou rejeitar. As portas do domínio não podem usar tipos do Spring Data (ADR-0002).

## Decisão

- `page` começa em 0; `size` tem padrão 20; um `size` acima de 100 é reduzido a 100; `size` igual a 0 ou valores negativos respondem 400.
- Ordenação por nome, de A a Z, com desempate por id.
- Tipos próprios `PageQuery` e `PageResult` no domínio; a resposta da API tem `content`, `page`, `size`, `totalElements` e `totalPages`.

## Consequências

- Um cliente que pede itens demais recebe o máximo, sem erro.
- O formato da resposta não depende do Spring Data.
- O adaptador de persistência converte `PageQuery` em `Pageable`.

## Como testar

Disponível a partir do PR 10.

1. Cadastre 25 colaboradores com nomes fictícios.
2. `GET /api/v1/employees` devolve 20 itens em ordem alfabética, com `totalElements` 25 e `totalPages` 2 (CA-12).
3. `GET /api/v1/employees?page=1` devolve os 5 restantes.
4. `GET /api/v1/employees?size=500` devolve `size` 100 na resposta (CA-13).
5. `GET /api/v1/employees?size=0` responde 400.
6. Inative um colaborador. `GET /api/v1/employees?status=INACTIVE` devolve só ele (CA-14).
