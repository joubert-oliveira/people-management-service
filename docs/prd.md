# PRD: people-management-service

> **Versão 1 (PR 2).** Fonte de verdade para as regras de negócio. A spec (`docs/spec.md`, PR 3) transforma este documento em contrato técnico: códigos HTTP, formato de erro, payloads e valores usados na API.

## 1. Contexto

O time de Gente & Gestão precisa de um serviço backend para manter o cadastro de colaboradores e a estrutura organizacional (departamentos e cargos), e para registrar de forma assíncrona os acontecimentos relevantes sobre cada colaborador.

O serviço é consumido por API. Não há interface de usuário.

## 2. Objetivos

- Cadastrar departamentos, cargos e colaboradores com dados consistentes: sem duplicidade de e-mail, de nome de departamento ou de centro de custo, e sem colaborador ligado a departamento ou cargo inexistente.
- Permitir listar colaboradores e buscá-los por departamento.
- Inativar colaboradores sem perder o histórico.
- Registrar cada criação e cada mudança de status de colaborador como evento, com log e histórico consultável no banco.

## 3. Escopo

| Operação | Rota |
|---|---|
| Criar departamento | `POST /departments` |
| Criar cargo | `POST /positions` |
| Criar colaborador | `POST /employees` |
| Listar colaboradores | `GET /employees` |
| Buscar colaboradores por departamento | `GET /employees/search?department=<nome>` |
| Inativar colaborador | `DELETE /employees/{id}` |

O prefixo de versão das rotas é definido na spec.

### Fora de escopo

- Autenticação e autorização.
- Edição dos dados de colaborador, departamento ou cargo.
- Listagem e consulta de departamentos e cargos.
- Exclusão física de qualquer registro.
- Reativação de colaborador (ver seção 9).

## 4. Entidades

| Entidade | Campos | Observação |
|---|---|---|
| Departamento | id, nome, código do centro de custo | |
| Cargo | id, título, nível | |
| Colaborador | id, nome, e-mail, departamento, cargo, data de criação, status | Departamento e cargo são referenciados pelo id |

## 5. Regras de negócio

### Departamento

- **RN-01.** Nome obrigatório e único entre os departamentos.
- **RN-02.** Código do centro de custo obrigatório, em texto livre, e único entre os departamentos. O tamanho máximo é definido na spec.

### Cargo

- **RN-03.** Título obrigatório.
- **RN-04.** Nível obrigatório, com um destes valores: Junior, Pleno, Senior.

### Colaborador

- **RN-05.** Nome, e-mail, departamento e cargo são obrigatórios.
- **RN-06.** O e-mail é único entre todos os colaboradores, ativos e inativos. A comparação ignora maiúsculas, e o e-mail é armazenado em minúsculas.
- **RN-07.** O departamento e o cargo informados precisam existir.
- **RN-08.** O status é ativo ou inativo.
- **RN-09.** A única transição de status é de ativo para inativo. Não há volta.
- **RN-10.** Remover um colaborador significa inativá-lo. O registro é mantido.
- **RN-11.** Remover um colaborador que já está inativo não é erro: a operação é aceita sem alterar nada e sem gerar evento. Remover um colaborador que não existe é rejeitado como não encontrado.

### Listagem e busca

- **RN-12.** A listagem de colaboradores é paginada: 20 itens por página por padrão, no máximo 100. A ordem padrão é por nome, de A a Z.
- **RN-13.** A listagem traz colaboradores de todos os status. Um filtro opcional de status restringe o resultado.
- **RN-14.** A busca por departamento recebe o nome do departamento e encontra o departamento cujo nome é exatamente esse, ignorando maiúsculas. Ela segue as mesmas regras de paginação, ordem e filtro de status da listagem (RN-12 e RN-13).

### Eventos

- **RN-15.** Criar um colaborador gera o evento de colaborador criado.
- **RN-16.** Inativar um colaborador gera o evento de mudança de status, com o status anterior e o novo. Só há evento quando o status de fato muda (ver RN-11).
- **RN-17.** Todo evento gera um log e um registro no histórico de eventos do colaborador. Um mesmo evento recebido mais de uma vez é registrado no histórico uma única vez.

## 6. Premissas

Pontos que o enunciado e as decisões acima não cobrem. Foram redigidos pelo agente e precisam ser confirmados ou alterados pelo autor antes do merge.

- **P-01.** Todo colaborador é criado com status ativo.
- **P-02.** A data de criação é definida pelo sistema no momento da criação e nunca muda.
- **P-03.** A unicidade do nome do departamento ignora maiúsculas ("RH" e "rh" são o mesmo nome). Sem isso, a busca de RN-14, que ignora maiúsculas, poderia encontrar dois departamentos.
- **P-04.** O título do cargo não precisa ser único, nem a combinação de título e nível.
- **P-05.** O e-mail precisa ter formato válido.
- **P-06.** O nome do colaborador não precisa ser único.
- **P-07.** Na busca, o nome do departamento é obrigatório. Um nome que não corresponde a nenhum departamento devolve uma página vazia, não um erro.
- **P-08.** Tamanhos máximos de campos e o empate na ordenação por nome são definidos na spec.

## 7. Critérios de aceite

Os testes citam estes ids. Códigos HTTP e formato de erro estão na spec, exceto os de RN-11, decididos aqui.

### Departamento

- **CA-01.** Criar departamento com nome e código de centro de custo válidos cria o departamento e devolve seus dados com o id.
- **CA-02.** Criar departamento com nome já usado, inclusive com outra combinação de maiúsculas, é rejeitado.
- **CA-03.** Criar departamento com código de centro de custo já usado é rejeitado.
- **CA-04.** Criar departamento sem nome ou sem código de centro de custo é rejeitado.

### Cargo

- **CA-05.** Criar cargo com título e nível válidos cria o cargo e devolve seus dados com o id.
- **CA-06.** Criar cargo com nível fora de Junior, Pleno e Senior é rejeitado.
- **CA-07.** Criar cargo sem título ou sem nível é rejeitado.

### Colaborador

- **CA-08.** Criar colaborador com dados válidos cria o colaborador com status ativo e data de criação, devolve seus dados com o id e gera o evento de colaborador criado.
- **CA-09.** Criar colaborador com e-mail já usado por outro colaborador, ativo ou inativo, e com qualquer combinação de maiúsculas, é rejeitado e não gera evento.
- **CA-10.** Criar colaborador com departamento ou cargo inexistente é rejeitado e não gera evento.
- **CA-11.** Criar colaborador sem algum campo obrigatório, ou com e-mail em formato inválido, é rejeitado e não gera evento.

### Listagem e busca

- **CA-12.** Listar sem parâmetros devolve a primeira página com até 20 colaboradores de todos os status, ordenados por nome.
- **CA-13.** Listar com tamanho de página acima de 100 é limitado a 100 ou rejeitado, conforme a spec.
- **CA-14.** Listar com filtro de status devolve só colaboradores com esse status.
- **CA-15.** Buscar por "rh" encontra os colaboradores do departamento "RH", com a mesma paginação, ordem e filtro de status da listagem.
- **CA-16.** Buscar por um departamento que não existe devolve uma página vazia.

### Inativação

- **CA-17.** Remover um colaborador ativo o torna inativo, mantém o registro e gera o evento de mudança de status de ativo para inativo.
- **CA-18.** Remover um colaborador já inativo responde 204, não altera nada e não gera evento.
- **CA-19.** Remover um colaborador que não existe responde 404.

### Eventos

- **CA-20.** Cada evento gerado aparece no log e no histórico de eventos do colaborador.
- **CA-21.** Um mesmo evento entregue duas vezes aparece uma única vez no histórico.

## 8. Requisitos não funcionais

Detalhados na spec e nos ADRs:

- o serviço roda com containers (PostgreSQL e Kafka) e sem containers;
- a API é documentada com Swagger;
- testes, documentação e exemplos usam apenas dados fictícios.

## 9. Evoluções previstas

- **Reativação de colaborador:** uma rota nova permitiria a transição de inativo para ativo, gerando o evento de mudança de status. Exige rever RN-09 e RN-11.
- **Edição de cadastros** e **consulta de departamentos e cargos**, hoje fora de escopo.
