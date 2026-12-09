# AI_USAGE: diário de engenharia com agentes

A documentação do kit de skills descreve o desenho. Este diário registra o que aconteceu de fato. Ele é atualizado em todo PR, não no fim.

> Rascunho inicial preparado pelo agente no PR 1. Trechos marcados com _(preencher)_ dependem do autor.

## 1. Setup

| Ferramenta e modelo | Uso | Por quê |
|---|---|---|
| Claude (app desktop), Claude Opus 5.5 | Leitura do enunciado, planejamento em rodadas de perguntas, configuração do GitHub pelo navegador integrado, fundação do repositório (PR 1) e PRD (PR 2) | _(preencher)_ |
| Claude Code, modelo _(preencher)_ | Desenvolvimento a partir do PR _(preencher)_ | _(preencher)_ |

| Configuração do agente | Desde | Motivo |
|---|---|---|
| `CLAUDE.md` | PR 1 (completo no PR 5) | Dar ao agente o contexto, as fontes de verdade e as regras de fluxo sem depender do prompt. |
| Regras de permissão em `.claude/settings.json` | PR 1 (finais no PR 5) | Commit, push e PR pedem confirmação; force push e `reset --hard` são negados; arquivos de segredo não podem ser lidos. |
| Hook `PreToolUse` que bloqueia arquivos sensíveis | PR 1 | Segunda camada: cobre comandos que as regras de permissão não analisam, como `python -c "open('.env')"`, e comandos que exibem variáveis de ambiente. |
| Hooks de formatação e de testes ao fim da tarefa | PR 5 | _(preencher)_ |
| Subagente revisor | PR 5 | _(preencher)_ |
| Skills em `.claude/skills/` | PR 6 | _(preencher)_ |

## 2. Divisão do trabalho

| Parte | Skill / agente livre / eu / ambos | Por quê |
|---|---|---|
| Planejamento (08/12) | Ambos | O agente leu o enunciado, fez perguntas em rodadas e listou opções; eu tomei todas as decisões. |
| Configuração do GitHub: ruleset da `main`, secret scanning e push protection | Agente, pelo navegador | Tarefa operacional. A confirmação em duas etapas eu digitei. |
| Fundação do repositório (PR 1) | Agente livre, com revisão minha antes do commit | Ainda não existem skills, e a estrutura é pequena o bastante para revisar por inteiro. |
| PRD (PR 2) | Ambos: o agente perguntou as pendências de negócio e redigiu; eu decidi as regras e revisei | As regras de negócio são decisão minha; a redação e a rastreabilidade (ids de regras e critérios de aceite) podem ser delegadas. |

**Como foi o início, antes das skills:** os PRs 1 a 5 (fundação, PRD, spec e ADRs, esqueleto com salvaguardas, configuração do agente) são feitos sem skills. As skills são criadas no PR 6, antes da primeira feature (PR 7), porque o enunciado exige que elas construam partes do sistema.

## 3. Decisões

| Nº | Decisão | O que o agente sugeriu | O que eu decidi                                                                                                                                                                  | Por quê | Referência |
|---|---|---|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---|---|
| D1 | Como tratar as ambiguidades do enunciado | Listou três caminhos sem recomendar: decidir e documentar, perguntar ao banco só o crítico, perguntar tudo antes | Decidir e documentar as premissas no PRD                                                                                                                                         | Com três dias de prazo, esperar resposta do banco travaria o trabalho. Preferi decidir pelo que faz sentido num cadastro de RH e deixar cada premissa escrita, para que qualquer uma possa ser revista depois sem retrabalho escondido. | `docs/prd.md` (PR 2) |
| D2 | Quando criar as skills | Construir primeiro uma fatia (Department ou Position) sem skills, revisada linha a linha, e extrair as skills dela | Criar as skills antes das features; o esqueleto do projeto vem antes das skills, sem skill                                                                                       | O enunciado exige que as skills construam partes do sistema | `CLAUDE.md` (ordem de trabalho) |
| D3 | Como evidenciar o uso do agente | Exportar as sessões, revisá-las e salvá-las em `docs/ai-sessions/` | Não exportar sessões; a evidência fica nos PRs e commits, indexados em `docs/ai-sessions/README.md`                                                                              | Exportar sessões exige baixar todo o histórico da conta e revisar cada conversa para tirar dados sensíveis, o que custa tempo e abre risco de vazamento. PRs e commits já são evidência aceita pelo enunciado, ficam no histórico e mostram o que o agente entregou e o que eu ajustei. | `docs/ai-sessions/README.md` |
| D4 | O que `DELETE /employees/{id}` faz | Listou as opções (inativar ou excluir fisicamente) sem recomendar | Inativação lógica                                                                                                                                                                | Num cadastro de RH, apagar um colaborador apaga junto um histórico que pode ser necessário em auditorias ou em questões trabalhistas. Inativar preserva o registro e ainda gera o evento de mudança de status que o enunciado pede. | `docs/prd.md` RN-10 |
| D5 | Status possíveis e reativação | Listou as opções sem recomendar | Ativo e inativo, sem volta; reativação documentada como evolução                                                                                                                 | Dois estados e uma única transição deixam o modelo simples e cabem no prazo. Reativar alguém é um caso real, mas tem regras próprias, então preferi documentar como evolução a entregar pela metade. | `docs/prd.md` RN-08, RN-09 e seção 9 |
| D6 | Critério da busca por departamento | Listou as opções (nome exato, parte do nome, centro de custo, id) sem recomendar | Nome exato ignorando maiúsculas; paginada; todos os status por padrão, com filtro opcional                                                                                       | O exemplo do enunciado é `?department=RH`: quem chama pensa no nome do departamento, não no id. A busca exata evita trazer "RH Corporativo" quando se pediu "RH", e ignorar maiúsculas evita erro bobo de digitação. Mantive paginação e filtro iguais aos da listagem para quem consome a API não precisar aprender duas regras. | `docs/prd.md` RN-14 |
| D7 | Unicidade do e-mail | Listou as opções sem recomendar | Único entre todos os colaboradores, ignorando maiúsculas                                                                                                                         | O e-mail identifica a pessoa. Se um colaborador inativo liberasse o e-mail, dois registros poderiam apontar para a mesma pessoa. E, na prática, quase nenhum provedor diferencia maiúsculas: "Ana@" e "ana@" chegam na mesma caixa. | `docs/prd.md` RN-06 |
| D8 | Comportamento da listagem | Listou as opções sem recomendar | Paginada (20 por padrão, máximo 100), por nome de A a Z, todos os status, filtro opcional de status                                                                              | Sem paginação, a listagem cresce junto com a empresa e fica lenta. 20 por página é um padrão comum, e o teto de 100 protege o serviço de consultas enormes. Ordenar por nome é o que alguém de RH espera ao procurar uma pessoa, e trazer todos os status evita esconder os inativos de quem precisa vê-los. | `docs/prd.md` RN-12 e RN-13 |
| D9 | Regras de cadastro | Listou as opções sem recomendar | Nível em lista fechada (Junior, Pleno, Senior); nome de departamento e centro de custo únicos; centro de custo em texto livre; colaborador exige departamento e cargo existentes | A lista fechada de níveis evita variações como "Sr", "Senior" e "Sênior" para a mesma coisa. Nome de departamento e centro de custo são únicos porque cada um identifica o departamento em relatórios e na contabilidade. O centro de custo ficou em texto livre porque o enunciado não define formato e cada empresa usa o seu. Exigir departamento e cargo existentes impede colaborador ligado a algo que não existe. | `docs/prd.md` RN-01 a RN-07 |
| D10 | DELETE de colaborador já inativo ou inexistente | Listou as opções (204, 409 ou 422 para inativo) sem recomendar | 204 sem novo evento; 404 para inexistente                                                                                                                                        | Repetir um DELETE não deveria ser erro: se a primeira chamada estourou o tempo e o cliente tenta de novo, o resultado esperado é o mesmo, o colaborador inativo. Por isso 204 e nenhum evento novo, o que também evita histórico duplicado. Já um id que não existe é erro de quem chamou, e o 404 deixa isso claro. | `docs/prd.md` RN-11 |
| D11 | Premissas não cobertas pelo enunciado nem pelas decisões | Redigiu as premissas P-01 a P-08 | _Aceitas_                                                                                                                                                                        | São consequências diretas das outras regras ou o comportamento mais comum num cadastro de RH. Deixá-las escritas evita que o agente decida sozinho na hora de implementar. | `docs/prd.md` seção 6 |

As decisões de arquitetura entram nesta tabela junto com os ADRs (PR 3).

## 4. Intervenções (mínimo 5)

| # | O que o agente fez | Como detectei | Como corrigi | O que mudou para não se repetir |
|---|---|---|---|---|
| 1 | No PR 2, ao registrar as decisões D4 a D11, inseriu as linhas depois de uma linha em branco. No Markdown, elas deixaram de fazer parte da tabela de decisões e apareceram como texto solto. | Revisando o `AI_USAGE.md` antes do commit. | O agente removeu a linha em branco e conferiu a estrutura de todas as tabelas dos arquivos alterados: cabeçalho e mesmo número de colunas em cada linha. | Por enquanto, a conferência das tabelas é feita a cada edição. Candidata a virar checagem automática quando houver CI (PR 4). |

## 5. Evolução das skills

| Skill | Primeira versão (PR 6) | Versão final | O que mudou e por quê |
|---|---|---|---|

## 6. Prompts e skills

### 6.1 Dois que funcionaram

**Candidato 1: planejamento em rodadas de perguntas (08/12)**

```text
Vamos planejar as tarefas do teste técnico (enunciado: https://gist.github.com/soamazyng/077201ba7c10a549f37419d308dbb0a2). Não escreva código nem crie arquivos nesta sessão.

Antes de propor qualquer plano, me faça perguntas, uma rodada por vez, sobre tudo o que for ambíguo ou depender de decisão minha: regras de negócio, arquitetura, mensageria, banco, prazo e meu nível de experiência. Não presuma respostas.

Com as minhas respostas, monte o plano dividido em fases. Cada fase vira um PR, com objetivo, entregáveis e critério de pronto. As skills do projeto devem ficar em .claude/skills/<nome>/SKILL.md e precisam ser criadas antes das features, porque o enunciado exige que elas construam partes do sistema.

Para cada skill que você sugerir, explique o problema que ela resolve e por que existe.
```

Por que funcionou (rascunho, revisar):

- separa perguntar de planejar e proíbe presumir, então nenhuma decisão ficou com o agente;
- lista os temas obrigatórios das perguntas, inclusive prazo e nível de experiência, que mudaram o tamanho do plano;
- fixa a forma do resultado (fase = PR, com objetivo, entregáveis e critério de pronto);
- dá a restrição junto com o motivo, o que permite ao agente raciocinar a partir dela.

**Candidato 2:** _(preencher)_

### 6.2 Um que falhou e como foi reescrito

_(preencher)_

## 7. Verificação

Como garanto a correção do que o agente entrega, além dos testes que ele mesmo gerou. Mecanismos previstos; no fim, registrar quais de fato pegaram erros.

- Revisão de todo diff antes do commit: regra no `CLAUDE.md` e confirmação obrigatória para `git commit` nas permissões.
- Regras de permissão e hook contra leitura de segredos (PR 1).
- ArchUnit, JaCoCo com 80% de cobertura, Spotless e CI obrigatório no ruleset da `main` (PR 4).
- Hooks de formatação e de testes ao fim da tarefa, e subagente revisor (PR 5).
- Critérios de aceite numerados no PRD e citados pelos testes (PR 2 em diante).

## 8. O que eu não deleguei, e por quê

- Todas as decisões de negócio e de arquitetura (rodadas de perguntas de 08/12). _(motivo: preencher)_
- A confirmação em duas etapas no GitHub. _(motivo: preencher)_

## 9. Números

| Etapa | Início | Fim | Duração |
|---|---|---|---|
| Planejamento e configuração do GitHub | 08/12 21:16 | 08/12 22:51 | ~1h35 |
| PR 1: fundação | 08/12 22:51 | 08/12 23:49 | ~1h |
| PR 2: PRD | 08/12 23:51 | 09/12 00:15 | ~25min |
| PR 3: spec e ADRs | _(preencher)_ | _(preencher)_ | |

- Tempo total aproximado: _(preencher no fim)_
- Percentual estimado de código escrito por agentes: _(preencher no fim)_
- Custo estimado: _(preencher no fim)_

## 10. O que eu faria diferente

_(preencher no fim)_
