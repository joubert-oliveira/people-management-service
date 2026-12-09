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
| Skills em `.claude/skills/` | PR 6 | Dar ao agente o padrão de cada camada, com exemplo, checklist e script de validação, antes da primeira feature (D2, D32). |

## 2. Divisão do trabalho

| Parte | Skill / agente livre / eu / ambos | Por quê |
|---|---|---|
| Planejamento (08/12) | Ambos | O agente leu o enunciado, fez perguntas em rodadas e listou opções; eu tomei todas as decisões. |
| Configuração do GitHub: ruleset da `main`, secret scanning e push protection | Agente, pelo navegador | Tarefa operacional. A confirmação em duas etapas eu digitei. |
| Fundação do repositório (PR 1) | Agente livre, com revisão minha antes do commit | Ainda não existem skills, e a estrutura é pequena o bastante para revisar por inteiro. |
| PRD (PR 2) | Ambos: o agente perguntou as pendências de negócio e redigiu; eu decidi as regras e revisei | As regras de negócio são decisão minha; a redação e a rastreabilidade (ids de regras e critérios de aceite) podem ser delegadas. |
| Spec e ADRs (PR 3) | Ambos: o agente perguntou em cinco rodadas e redigiu a spec e os 21 ADRs; eu decidi e revisei | As decisões técnicas são minhas; a redação, a rastreabilidade com o PRD e o passo a passo de teste de cada ADR podem ser delegados. |
| Esqueleto e salvaguardas (PR 4) | Agente livre, com o build rodado por mim na minha máquina | Ainda não há skills; o esqueleto é feito antes delas (D2). O agente não consegue baixar dependências no ambiente dele, então a verificação do build é minha. |
| Configuração do GitHub depois do PR 4: CI obrigatório e só merge commit no ruleset | Agente, pelo navegador | Tarefa operacional. A confirmação em duas etapas eu digitei. |
| Configuração do agente (PR 5) | Agente livre, com revisão minha | Ainda não há skills. Os hooks foram testados pelo agente com um `gradlew` falso antes de ligar. |
| Kit de skills v1 (PR 6) | Ambos: eu decidi os pontos em aberto (D51 a D54); o agente redigiu as cinco skills e os ADRs 0022 e 0023 e testou os scripts; eu revisei | As skills fixam o padrão de todo o código que vem depois, então as escolhas que mudam a arquitetura são minhas. A redação, os exemplos e os testes dos scripts podem ser delegados. |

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
| D12 | Arquitetura e camadas | Listou Clean e Hexagonal sem recomendar | Hexagonal, com as quatro camadas do enunciado | O enunciado aceitava Clean ou Hexagonal. Escolhi a hexagonal porque ela deixa explícito o que entra e o que sai do sistema (API, banco, Kafka) e permite trocar um adaptador sem mexer no núcleo, como no perfil `standalone`, em que o Kafka dá lugar ao Spring Events. | `docs/adr/` ADR-0001 |
| D13 | Onde ficam as portas | Listou as opções sem recomendar; apontou que a porta usada pelo serviço de unicidade precisa ficar no domínio | Portas de saída no domínio, de entrada na aplicação | O serviço de unicidade é do domínio e precisa consultar dados, então a porta dele tinha de ficar no domínio. Coloquei as outras portas de saída junto para não ter contratos de persistência espalhados em dois lugares. | `docs/adr/` ADR-0002 |
| D14 | Limites da camada de aplicação | Listou as opções sem recomendar | Pode usar Spring (`@Service`, `@Transactional`); casos de uso devolvem DTOs | O enunciado só proíbe framework no domínio. Com Spring na aplicação, o `@Transactional` fica exatamente onde salvo o agregado e o Outbox juntos, sem montar transação na mão. Devolver DTOs evita que mudanças no modelo de domínio vazem para a API. | `docs/adr/` ADR-0003 |
| D15 | Persistência sem framework no domínio | Listou as opções sem recomendar (mapper manual, MapStruct, `orm.xml`) | Entidades JPA separadas, com mapper manual | Anotar o domínio com JPA quebraria o requisito de domínio sem framework. O mapper manual é o mais explícito e fácil de depurar. O MapStruct economizaria código, mas traz um processador de anotações e mais um lugar para o agente errar sem eu ver. | `docs/adr/` ADR-0004 |
| D16 | Geração dos identificadores | Listou as opções sem recomendar | UUID gerado no domínio | Com o id gerado no domínio, o evento de criação já nasce com ele, sem esperar o banco. E ids não sequenciais não revelam quantos colaboradores existem, o que num banco faz diferença. | `docs/adr/` ADR-0005 |
| D17 | Quem cria os eventos de domínio | Listou as opções sem recomendar | O agregado registra; o caso de uso publica | A regra de que só há evento quando o status muda depende do estado do colaborador. Com o agregado registrando o evento, essa regra fica junto da regra que muda o status, e dá para testar sem subir o Spring. | `docs/adr/` ADR-0006 |
| D18 | Onde garantir a unicidade | Listou as opções sem recomendar | Serviço de domínio e constraint no banco | A checagem no serviço de domínio deixa a regra visível e com uma mensagem clara. A constraint no banco cobre o que a checagem não pega: duas requisições ao mesmo tempo com o mesmo e-mail. | `docs/adr/` ADR-0007 |
| D19 | Mensageria, tópicos e chave | Listou as opções sem recomendar; lembrou da falta de experiência prática com brokers | Kafka, um tópico por evento, `employeeId` como chave | O enunciado prefere Kafka, e quis encarar a parte em que tenho menos experiência em vez de fugir dela. Um tópico por evento deixa cada consumidor assinar só o que precisa, e a chave `employeeId` garante a ordem dos eventos de um mesmo colaborador. | `docs/adr/` ADR-0008 |
| D20 | Dados pessoais em eventos e logs | Listou as opções sem recomendar; lembrou que logs têm acesso mais amplo que o banco | Payload com snapshot completo; logs só com ids, tipo e status | O snapshot completo deixa o evento útil sozinho, sem obrigar quem consome a chamar a API. Já os logs costumam ir para ferramentas que muita gente acessa, então ali ficam só ids e status: nome e e-mail não têm o que fazer num log. | `docs/adr/` ADR-0009 |
| D21 | Outbox | Listou as opções sem recomendar; depois, ao revisar o prazo, ofereceu tirá-lo do escopo para ganhar tempo | Manter o Outbox, com relay por polling | Sem Outbox, uma queda entre salvar e publicar perde o evento, e publicar antes de salvar pode anunciar algo que não aconteceu. Mesmo com o prazo curto, preferi manter, porque é o tipo de garantia que um sistema bancário precisa ter. O polling é mais simples de entender e testar que o CDC. | `docs/adr/` ADR-0010 |
| D22 | Duplicatas e formato do histórico | Listou as opções sem recomendar | Deduplicar pelo id do evento; histórico com tipo e payload JSON | Com o Outbox, um evento pode chegar duas vezes, então o histórico precisa aceitar reprocessamento sem duplicar. Guardar tipo e payload, em vez de colunas específicas, evita uma migration a cada evento novo. | `docs/adr/` ADR-0011 |
| D23 | Execução sem container | Listou as opções sem recomendar | Perfil `standalone` com H2 e Spring Events, mantendo o Outbox | O enunciado exige rodar sem container. Trocar só o adaptador de publicação mantém o mesmo caminho de código nos dois perfis, inclusive o Outbox, então o que roda sem container é o mesmo que roda com Kafka. | `docs/adr/` ADR-0012 |
| D24 | Banco, migrations e coluna JSON | Listou as opções sem recomendar; propôs a coluna normalizada para a unicidade que ignora maiúsculas | PostgreSQL como padrão, H2 sem container, Flyway, JSON em texto | O PostgreSQL é o preferido do enunciado e o mais próximo de produção; o H2 existe só para rodar sem container. Guardar o JSON como texto permite uma única sequência de migrations para os dois bancos, e hoje nenhuma regra precisa consultar dentro do JSON. | `docs/adr/` ADR-0013 |
| D25 | Versionamento e documentação da API | Listou as opções sem recomendar | Versão na URI (`/api/v1`); springdoc gerando o Swagger a partir do código | Versão na URI é a forma mais fácil de enxergar e de testar. Gerar o Swagger a partir do código garante que a documentação nunca fique desatualizada; o papel de contrato antes do código já é da spec. | `docs/adr/` ADR-0014 |
| D26 | Formato de erro e códigos HTTP | Listou as opções sem recomendar | Problem Details; 409 para duplicidade, 422 para referência inexistente | Problem Details é padrão e o Spring já suporta. Usei 409 quando o pedido conflita com algo que já existe e 422 quando ele aponta para um departamento ou cargo que não existe, deixando o 404 só para o recurso da própria rota. | `docs/adr/` ADR-0015 |
| D27 | Página acima de 100 itens | Listou as opções sem recomendar | Reduzir a 100 | Rejeitar um pedido só porque pediu itens demais pune o cliente sem necessidade. Reduzir a 100 protege o serviço e ainda entrega uma resposta útil. | `docs/adr/` ADR-0016 |
| D28 | Versões e build | Listou as combinações de versões, com o fim do suporte do Boot 3.5 e o Java da IDE como contexto, sem recomendar | Java 21, Spring Boot 4.2, Gradle com Kotlin DSL | Java 21 é LTS e é o que já uso na IDE. A linha 3.5 do Boot saiu do suporte, então fui para a 4.2, a mais recente, sabendo que preciso confirmar a compatibilidade das bibliotecas logo no esqueleto. Gradle com Kotlin DSL dá um build tipado, com autocompletar. | `docs/adr/` ADR-0017 |
| D29 | Testes que o agente roda ao fim da tarefa | Listou as opções sem recomendar | Unitários e ArchUnit; integração só no CI | O agente roda os testes ao fim de cada tarefa, e subir containers toda vez deixaria esse ciclo lento a ponto de atrapalhar. Unitários e ArchUnit dão retorno em segundos; a integração roda no CI, que é obrigatório para o merge. | `docs/adr/` ADR-0018 |
| D30 | Salvaguardas automáticas | Listou as opções sem recomendar | ArchUnit, JaCoCo com 80% (sem `main` e configuração), Spotless com google-java-format, CI obrigatório no ruleset | Skill ajuda, mas não impede erro. Essas travas rodam no build, então valem para mim e para o agente, na minha máquina e no CI. Tirei a classe `main` e as de configuração da cobertura porque testá-las não diz nada sobre as regras de negócio. | `docs/adr/` ADR-0019 |
| D31 | Fluxo de trabalho no Git | Propôs Conventional Commits; listou as estratégias de merge sem recomendar | Branches semânticas, Conventional Commits, merge commit | Como não vou exportar as sessões, o histórico do Git é a evidência do trabalho. Branches e commits padronizados deixam esse histórico legível, e o merge commit preserva cada commit do PR, inclusive as correções que fiz sobre o que o agente entregou. | `docs/adr/` ADR-0020 |
| D32 | Recorte e conteúdo das skills, configuração do agente | Listou as opções sem recomendar; depois sugeriu as cinco skills por camada | Skills por camada com exemplos, checklists e scripts; `CLAUDE.md`, permissões, três hooks e subagente revisor | Cada camada tem padrões próprios e é onde o agente erra de jeitos diferentes, como anotar JPA no domínio ou expor entidade na API. Skills pequenas, uma por camada, são mais fáceis de revisar e corrigir. Exemplos, checklists e scripts dão ao agente o padrão e a mim uma forma de conferir. | `docs/adr/` ADR-0021 |
| D33 | Formato e granularidade dos ADRs | Listou as opções (um por decisão ou agrupados; Nygard, MADR ou enxuto). Ao escrever, juntou facetas de uma mesma decisão num ADR só e chegou a 21 | Um ADR por decisão, no formato Nygard, com passo a passo para eu testar cada decisão | Um ADR por decisão facilita encontrar e substituir uma decisão sem mexer nas outras. O Nygard é curto, e o passo a passo de teste foi pedido meu: quero conseguir provar cada decisão depois de implementada, não só descrevê-la. | `docs/adr/README.md` |
| D34 | PRs 8 e 9 | Ofereceu juntá-los para ganhar tempo | Manter separados | Separados, os PRs mostram claramente o que mudou nas skills depois da primeira falha e o efeito disso na feature seguinte. É exatamente a evolução que o enunciado pede para registrar. | `CLAUDE.md` (ordem de trabalho) |
| D35 | Premissas técnicas não cobertas pelas decisões | Redigiu as premissas PT-01 a PT-10 | Aceitas | São detalhes que as decisões anteriores não cobriam, mas que o código precisa ter definidos. Aceitei como estão porque seguem o comportamento mais comum, como página começando em 0 e desempate por id, ou decorrem de escolhas já feitas, como a coluna normalizada, que vem de rodar a mesma migration no PostgreSQL e no H2. Deixá-las escritas evita que o agente decida sozinho na hora de implementar. | `docs/spec.md` seção 13 |
| D36 | Distribuição do Java no CI e na imagem Docker | Listou Temurin e Corretto sem recomendar | Corretto, a mesma do meu IntelliJ | É a mesma distribuição que já uso no IntelliJ. Com o mesmo JDK na minha máquina, no CI e na imagem, um comportamento diferente entre os ambientes não vem de troca de distribuição. | `.github/workflows/ci.yml`, `Dockerfile` |
| D37 | Versão do PostgreSQL | Listou 17 e 18 sem recomendar | 18 | Não há legado nem restrição de versão neste serviço, então fui na mais recente, que terá suporte por mais tempo. Os testes com Testcontainers usam a mesma versão do Compose, então o que passa no teste é o que roda. | `docker-compose.yml`, testes de integração |
| D38 | Como validar o build, já que o agente não consegue baixar dependências | Listou três caminhos: liberar domínios para o agente, eu rodar na minha máquina, ou só pelo CI | Eu rodo o build na minha máquina | Liberar domínios para o agente levaria tempo de configuração que eu não tinha, e depender só do CI deixaria o ciclo de correção lento. Rodando na minha máquina, vejo o erro na hora e ainda confiro com os meus olhos o que o agente entregou. | Descrição do PR 4 |
| D39 | Detalhes de ferramenta não cobertos pelos ADRs | Escolheu sozinho e registrou na descrição do PR: Gradle 9.9.2, springdoc 3.2.0, Spotless 8.11.0, ArchUnit 1.5.1 (biblioteca, sem engine), BOM do Boot via `platform`, imagem Alpine, perfil `app` no Compose | Aceitos | São escolhas de ferramenta que não mudam a arquitetura e que conferi rodando o build: as versões são as estáveis mais recentes e compatíveis com o Spring Boot 4.2, e o resto deixa o build e a imagem mais simples. Mantive registradas para ficar claro que foram do agente. | `build.gradle.kts`, `Dockerfile`, `docker-compose.yml` |
| D40 | Commit, push e PR pelo agente | Listou as opções (pedir confirmação, liberar, proibir) sem recomendar | Proibidos: só eu commito, faço push e abro PR | Commit e push são o momento em que o trabalho entra no histórico, e o histórico é a evidência do projeto. Quero revisar cada diff antes; deixando proibido na configuração, isso não depende de eu lembrar de negar na hora. | `docs/ai-kit/permissions.md` |
| D41 | Comandos que o agente roda sem pedir | Listou as opções sem recomendar | `./gradlew test`, `spotlessApply`, `check`, `integrationTest`, `bootRun` e `docker compose` | São os comandos que o agente usa para verificar o próprio trabalho. Pedir permissão a cada teste só criaria atrito e incentivaria pular a verificação. Nenhum deles muda o repositório nem sai da minha máquina. | `docs/ai-kit/permissions.md` |
| D42 | Acesso do agente à internet | Listou as opções sem recomendar | Só documentação técnica sem pedir; o resto pede confirmação | Consultar a documentação oficial evita que o agente invente APIs, principalmente no Spring Boot 4, que mudou bastante coisa. Fora dessa lista, o conteúdo é imprevisível, então prefiro aprovar caso a caso. | `docs/ai-kit/permissions.md` |
| D43 | Escopo do hook de formatação | Listou as opções sem recomendar | Só o arquivo editado, a cada edição | Formatar só o arquivo editado é rápido o bastante para rodar a cada edição sem atrapalhar. Rodar no projeto todo a cada mudança deixaria o agente esperando à toa. | `.claude/hooks/format-java.sh` |
| D44 | O que fazer quando os testes falham ao encerrar | Listou as opções sem recomendar | Impedir o encerramento até corrigir | Se os testes falham, a tarefa não está pronta, e não quero receber de volta um trabalho quebrado. O próprio Claude Code limita as tentativas seguidas, então não há risco de ficar preso num loop. | `.claude/hooks/run-unit-tests.sh` |
| D45 | O que o revisor confere e quando roda | Listou as opções sem recomendar | Camadas e ADRs, critérios de aceite com teste, dados pessoais e segredos, checklists das skills; roda sempre antes de encerrar | As travas automáticas pegam a estrutura, mas não pegam um critério de aceite sem teste ou um dado pessoal num log. O revisor cobre esse meio-termo, e rodando sempre antes de encerrar, não depende de eu lembrar de pedir. | `.claude/agents/code-reviewer.md` |
| D46 | Modelo do revisor | Listou as opções (o mesmo da sessão, Opus, Sonnet) sem recomendar | Sonnet | A revisão segue um checklist objetivo e roda em toda tarefa, então custo e velocidade pesam mais que profundidade. O julgamento final continua sendo meu, na revisão do diff. | `.claude/agents/code-reviewer.md` |
| D47 | Onde fica a documentação do kit | Listou as opções sem recomendar | Pasta `docs/ai-kit/`, com visão geral, política de dados e permissões | Uma pasta separa os três assuntos que o enunciado pede (kit, dados e permissões) em arquivos fáceis de achar e de linkar no README, sem um documento único gigante. | `docs/ai-kit/README.md` |
| D48 | Categorias de dados que nunca chegam ao modelo | Listou quatro categorias sem recomendar. Quando só segredos foi marcado, apontou o conflito com o `CLAUDE.md` e o ADR-0009 e perguntou de novo | As quatro: segredos e credenciais, dados pessoais reais, dados e logs de produção, informação interna do banco | Num banco, segredo não é o único risco: dados pessoais, dados de produção e informação interna também não podem sair da máquina. Na primeira resposta marquei só segredos; o agente apontou que isso contradizia o que eu mesmo já tinha decidido no `CLAUDE.md` e no ADR-0009, e corrigi. | `docs/ai-kit/data-policy.md` |
| D49 | CI falhar quando o build usa recurso obsoleto | Propôs `--warning-mode fail` depois da intervenção 2 | Aplicar | A intervenção 2 mostrou que um recurso obsoleto passa despercebido se for só um aviso. Fazendo o CI falhar, o erro aparece no PR em vez de estourar na próxima versão do Gradle. | `.github/workflows/ci.yml` |
| D50 | Detalhes dos hooks e permissões que não foram perguntados | Escolheu sozinho: o hook de testes só roda se houver mudança no código; lista de domínios de documentação liberados; manteve `git reset --hard` proibido; deu ao revisor o Bash para ler o `git diff` | Aceitos | Conferi cada detalhe e todos seguem a intenção das decisões: o hook de testes não gasta tempo quando nada mudou, a lista de domínios é só de documentação oficial, o `reset --hard` apaga trabalho sem volta, e o revisor precisa do `git diff` para saber o que mudou. | `.claude/settings.json`, `.claude/hooks/` |
| D51 | Como a API distingue os erros de negócio sem depender do domínio | Apontou que o tratamento de erros, em `interfaces`, precisaria conhecer as exceções de domínio, o que contraria o ADR-0003 e a regra do ArchUnit; listou as opções (a aplicação traduzir, ou abrir uma exceção na regra) sem recomendar | A aplicação traduz: `ApplicationException` com um `ErrorCode`, e `interfaces` conhece só ela | _(preencher)_ | `docs/adr/` ADR-0022 |
| D52 | Organização dos pacotes dentro de cada camada | Listou as opções (por agregado ou por tipo de classe) sem recomendar | Por tipo: `domain.model`, `domain.exception`, `application.port.in` e assim por diante | _(preencher)_ | `docs/adr/` ADR-0023 |
| D53 | Com que código ilustrar os exemplos das skills | Listou as opções sem recomendar | Um agregado fictício, `Team`, que não existe no projeto | _(preencher)_ | `.claude/skills/*/examples.md` |
| D54 | O que os scripts de validação das skills conferem | Listou as opções sem recomendar | Os padrões proibidos de cada camada, por busca no código, e o `ArchitectureTest` | _(preencher)_ | `.claude/skills/*/scripts/validate.sh` |
| D55 | Detalhes das skills que não foram perguntados | Escolheu sozinho: `ErrorCode` com categoria; erros de busca lançados pela aplicação; `saveAndFlush` com a constraint traduzida pelo nome; nomes dos pacotes e das classes; `DomainEvent` selada, com `switch` que obriga a mapear o tópico de cada evento novo; catálogo de títulos de erro com `switch` sobre o `ErrorCode`; teste de controller com `MockMvcBuilders.standaloneSetup`; opção `--static-only` nos scripts; a lista de recortes não adotados na documentação do kit | _(preencher)_ | _(preencher)_ | ADR-0022, ADR-0023, `.claude/skills/`, `docs/ai-kit/README.md` |

## 4. Intervenções (mínimo 5)

| # | O que o agente fez | Como detectei | Como corrigi | O que mudou para não se repetir |
|---|---|---|---|---|
| 1 | No PR 2, ao registrar as decisões D4 a D11, inseriu as linhas depois de uma linha em branco. No Markdown, elas deixaram de fazer parte da tabela de decisões e apareceram como texto solto. | Revisando o `AI_USAGE.md` antes do commit. | O agente removeu a linha em branco e conferiu a estrutura de todas as tabelas dos arquivos alterados: cabeçalho e mesmo número de colunas em cada linha. | Por enquanto, a conferência das tabelas é feita a cada edição. Candidata a virar checagem automática quando houver CI (PR 4). |
| 2 | No PR 4, registrou a tarefa `integrationTest` no `build.gradle.kts` com a sintaxe `by tasks.registering`, que o Gradle 9 marca como obsoleta e o Gradle 10 vai remover. | Rodando `./gradlew check --warning-mode all` na minha máquina, depois de o Gradle avisar que havia recursos obsoletos no build. | O agente trocou pela forma recomendada, `tasks.register<Test>("integrationTest")`. | O CI passou a rodar com `--warning-mode fail` (D49): qualquer recurso obsoleto do Gradle quebra o build. |

## 5. Evolução das skills

| Skill | Primeira versão (PR 6) | Versão final | O que mudou e por quê |
|---|---|---|---|
| `domain-model` | Passos para value objects, agregado (`create` e `restore`, sem setters), eventos, porta, serviço de unicidade e exceções seladas; checklist; exemplos com `Team`; script com 4 buscas e o `ArchitectureTest` | | |
| `application-use-case` | Porta de entrada, comando, DTO e serviço com `@Transactional`, tradução de exceções (ADR-0022), `Clock` injetado e eventos entregues ao Outbox; teste com Mockito; script com 3 buscas, conferência de `@Service` e `@Transactional` e o `ArchitectureTest` | | |
| `persistence-adapter` | Migration portável com constraints nomeadas, entidade, repositório, mapper manual, adaptador com `saveAndFlush` e tradução de constraint; testes do mapper e de integração; script com 7 buscas e o `ArchitectureTest` | | |
| `rest-adapter` | Controller em `/api/v1` com a porta de entrada, requisição validada, resposta, springdoc, tratamento de erros em Problem Details com catálogo; teste com `standaloneSetup` e de integração; script com 4 buscas e o `ArchitectureTest` | | |
| `messaging-adapter` | Envelope com `switch` sobre os eventos, Outbox, relay por polling, publicadores Kafka e Spring Events, consumidores idempotentes, logs sem dado pessoal; exemplos ainda não compilados; script com 4 buscas e o `ArchitectureTest` | | |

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
- Scripts de validação de cada skill (PR 6): buscas pelos erros típicos da camada e o `ArchitectureTest`. Antes da entrega, rodaram no esqueleto, no código dos próprios exemplos e contra violações plantadas numa cópia; o teste com os exemplos pegou um falso positivo, corrigido antes da revisão.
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
| PR 3: spec e ADRs | 09/12 00:20 | 09/12 13:00 | ~1h, mais a revisão |
| PR 4: esqueleto e salvaguardas | 09/12 13:02 | 09/12 14:20 | ~1h20 |
| PR 5: configuração do agente | 09/12 14:30 | 09/12 16:03 | ~1h35 |
| PR 6: kit de skills v1 | 09/12 16:04 | _(preencher)_ | |

- Tempo total aproximado: _(preencher no fim)_
- Percentual estimado de código escrito por agentes: _(preencher no fim)_
- Custo estimado: _(preencher no fim)_

## 10. O que eu faria diferente

_(preencher no fim)_
