# Kit de engenharia com agentes

O kit é o conjunto de instruções, travas e skills que fazem o agente (Claude Code) trabalhar dentro dos padrões do projeto. Ele existe para que a qualidade não dependa do prompt de cada sessão nem da memória de quem pede.

O desenho das decisões está nos ADRs (principalmente ADR-0019 e ADR-0021). O que aconteceu de fato, com erros e correções, está no `AI_USAGE.md`.

## Peças

| Peça | Onde | O que faz |
|---|---|---|
| Contexto do projeto | `CLAUDE.md` | Diz ao agente o que é o projeto, quais são as fontes de verdade, os comandos e as regras de fluxo |
| Permissões | `.claude/settings.json` | Libera os comandos de rotina, proíbe commit, push e PR, e bloqueia a leitura de segredos ([detalhes](permissions.md)) |
| Hook de segredos | `.claude/hooks/block-sensitive-files.sh` | Antes de cada ação, bloqueia acesso a arquivos de segredo e a variáveis de ambiente |
| Hook de formatação | `.claude/hooks/format-java.sh` | Depois de cada edição, formata o arquivo Java editado com o Spotless |
| Hook de testes | `.claude/hooks/run-unit-tests.sh` | Antes de o agente encerrar, roda `./gradlew test`; se falhar, impede o encerramento |
| Revisor | `.claude/agents/code-reviewer.md` | Subagente que revisa as mudanças contra spec, ADRs, PRD e política de dados antes do encerramento |
| Skills | `.claude/skills/` | Padrão de cada camada, com passos, checklist, exemplos e script de validação ([detalhes](#skills)) |
| Política de dados | [`data-policy.md`](data-policy.md) | O que nunca pode chegar ao modelo e como isso é garantido |

As travas do build e do CI (ArchUnit, JaCoCo, Spotless e o CI obrigatório na `main`) não fazem parte do kit, mas valem para o agente do mesmo jeito: são elas que pegam o que escapar das instruções.

## Fluxo de uma tarefa com o agente

1. O agente lê o `CLAUDE.md` ao iniciar e consulta o PRD, a spec e os ADRs do assunto.
2. Para uma feature, usa as skills na ordem do `CLAUDE.md` e roda o script de validação de cada uma antes de passar para a próxima.
3. A cada arquivo Java editado, o hook de formatação aplica o Spotless.
4. Antes de encerrar, o agente chama o revisor e corrige o que bloqueia.
5. Ao tentar encerrar, o hook de testes roda `./gradlew test`. Se falhar, o agente continua até corrigir.
6. A pessoa revisa o diff, faz os commits e abre o PR. O CI roda o `./gradlew check` completo e bloqueia o merge se falhar.

## Como outra pessoa do time usa o kit

- **Para começar:** clonar o repositório e abrir o Claude Code na raiz. O `CLAUDE.md`, as permissões, os hooks e o revisor são carregados sozinhos, porque estão versionados.
- **Pré-requisitos no Windows:** o Git for Windows (o Claude Code roda os hooks no Git Bash) e o Java 21 no `JAVA_HOME`.
- **Ajustes pessoais:** vão em `.claude/settings.local.json`, que não é versionado. Uma regra de `deny` do arquivo do projeto não pode ser desfeita por ele.

## Como o kit evolui

- **Mudou um ADR:** revisar a skill da camada afetada, o checklist do revisor e, se for o caso, as regras do ArchUnit. O ADR novo cita o que foi atualizado.
- **O agente errou de um jeito novo:** registrar a intervenção no `AI_USAGE.md` e decidir onde a correção mora. Pode ser uma trava automática (melhor), uma regra no checklist do revisor ou uma instrução na skill.
- **Nova categoria de dado sensível:** atualizar a `data-policy.md` e, se der para reconhecer pelo nome do arquivo, o hook de segredos.

## Skills

São cinco skills, uma por camada (ADR-0021, D32), usadas nesta ordem numa feature:

```text
domain-model → application-use-case → persistence-adapter → rest-adapter → messaging-adapter (se houver eventos)
```

Cada uma entrega à seguinte o que ela precisa: o domínio entrega o agregado, as portas e as exceções; a aplicação entrega as portas de entrada; a persistência implementa as portas de saída; a API e os consumidores chamam as portas de entrada.

### O que cada skill tem

| Arquivo | Para quê |
|---|---|
| `SKILL.md` | Quando usar, ADRs a ler, em que pacote cada arquivo fica (ADR-0023), passos e validação |
| `checklist.md` | O que conferir antes de passar para a próxima skill; o revisor também usa |
| `examples.md` | Código de referência com um agregado fictício, `Team`, que não existe no projeto (D53) |
| `scripts/validate.sh` | Procura no código os erros típicos da camada e roda o `ArchitectureTest` (D54). Com `--static-only`, pula o Gradle |

O `SKILL.md` libera o próprio script no frontmatter (`allowed-tools`), então o agente o roda sem pedir permissão.

### domain-model

- **Problema:** é a camada em que um erro do agente custa mais e aparece menos: anotação JPA ou Spring no domínio, setter público que deixa o agregado inválido, `Instant.now()` que prende o teste ao relógio, regra de evento fora do agregado.
- **Recorte:** só o domínio (agregado, value objects, eventos, porta de saída, serviço de unicidade e exceções). Não sabe nada de banco nem de API, por isso é testada sem Spring.
- **Ligações:** ADR-0001, 0002, 0005, 0006, 0007, 0022 e 0023. Todo evento novo entra na lista `permits` da interface selada `DomainEvent`, o que obriga a `messaging-adapter` a mapeá-lo.
- **O script confere:** imports de framework, setters públicos, leitura do relógio e anotações JPA no domínio.

### application-use-case

- **Problema:** é onde a transação, a tradução de erros e a gravação dos eventos se encontram. Esquecer qualquer uma das três passa no teste unitário e quebra em produção: evento perdido, ou 500 no lugar de 409.
- **Recorte:** porta de entrada, comando, DTO e serviço, com a tradução das exceções de domínio (ADR-0022). Não conhece JPA, HTTP nem Kafka.
- **Ligações:** ADR-0003, 0006, 0010, 0016 e 0022. Usa o que a `domain-model` entregou; a `persistence-adapter` implementa as portas que ela usa.
- **O script confere:** imports de JPA, web, Kafka, Spring Data, `infrastructure` e `interfaces`; relógio lido direto; serviço sem `@Service` ou sem `@Transactional`.

### persistence-adapter

- **Problema:** com o domínio sem JPA (ADR-0004), cada agregado precisa de entidade, mapper e adaptador separados, e cada um tem um erro típico: relacionamento JPA entre agregados, mapper que perde um campo, constraint violada virando 500, migration que roda no PostgreSQL e quebra no H2.
- **Recorte:** migration, entidade, repositório Spring Data, mapper, adaptador e a configuração dos serviços de domínio. A migration fica aqui porque muda junto com a entidade.
- **Ligações:** ADR-0004, 0007, 0013, 0016 e 0022. Implementa as portas da `domain-model`; a `messaging-adapter` segue o mesmo padrão para as tabelas do Outbox e do histórico.
- **O script confere:** nome das migrations, SQL que não roda nos dois bancos, `@Entity` fora do pacote, relacionamentos JPA, `save` no lugar de `saveAndFlush` no adaptador, mapper sem teste e `ddl-auto` diferente de `validate`.

### rest-adapter

- **Problema:** a API é o contrato com quem consome. Os erros típicos são expor objeto do domínio, criar rota fora da versão, aceitar corpo sem validação e devolver erro que repete o e-mail enviado.
- **Recorte:** controller, requisição, resposta, documentação springdoc e o tratamento de erros, criado uma vez e estendido a cada `ErrorCode` novo.
- **Ligações:** ADR-0003, 0009, 0014, 0015, 0016 e 0022. Chama as portas de entrada da `application-use-case`. O catálogo de títulos usa um `switch` sobre o `ErrorCode`, então um código novo sem texto não compila.
- **O script confere:** rota fora de `/api/v1`, `@RequestBody` sem `@Valid`, import do domínio e controller dependendo da implementação em vez da porta.

### messaging-adapter

- **Problema:** é a parte em que tenho menos experiência prática (D19) e a mais fácil de errar sem perceber: evento publicado fora da transação ou fora de ordem, consumidor que duplica o histórico, log com dado pessoal.
- **Recorte:** Outbox, envelope, relay, publicadores dos dois perfis, consumidores e casos de uso de log e de histórico. É separada das outras porque só o `Employee` emite eventos e porque o fluxo atravessa três camadas.
- **Ligações:** ADR-0008 a 0013. Recebe os eventos pela porta `DomainEventOutbox`, usada pela `application-use-case`, e grava as tabelas no padrão da `persistence-adapter`.
- **O script confere:** log com nome, e-mail ou a mensagem inteira; `@KafkaListener` sem `groupId`; consumidor fora de `interfaces.messaging`; publicador sem `@Profile`.

### Como os scripts foram testados

Antes de entregar a v1, cada script rodou com `--static-only` em três situações:

1. **No esqueleto atual:** nenhum falso positivo.
2. **Numa cópia com o código dos próprios exemplos:** o script da `messaging-adapter` acusou um falso positivo. Ele procurava `groupId` só na linha do `@KafkaListener`, e o google-java-format quebra a anotação em várias linhas. A busca passou a juntar as linhas da anotação, o mesmo foi feito para `@RequestMapping`, e todos passaram.
3. **Numa cópia com uma violação plantada para cada busca:** todas foram encontradas, e `status.name()` num log não foi confundido com o nome de uma pessoa.

A parte do Gradle (`ArchitectureTest`) só roda na máquina do autor (D38).

### Como as skills evoluem

- **PR 7:** o Department é feito com as quatro primeiras skills. O que o agente errar mesmo seguindo a skill vira intervenção no `AI_USAGE.md`.
- **PR 8 (v2):** as correções entram nas skills, de preferência como busca no script ou regra no ArchUnit, e os exemplos trocam o `Team` pelo Department real.
- **PR 9:** o Position é feito com a v2, para ver se as correções funcionaram.
- **PR 11:** primeira vez que a `messaging-adapter` é usada. Os detalhes de API do Kafka e do Jackson 3 nos exemplos ainda não foram compilados e serão confirmados ali.

A tabela de evolução (primeira versão, versão final e o porquê de cada mudança) está na seção 5 do `AI_USAGE.md`.

### Recortes considerados e não adotados

- **Uma skill única para a feature inteira:** ficaria longa, misturaria padrões de camadas diferentes, e corrigir uma camada exigiria mexer na skill toda.
- **Skill só de migrations:** a migration muda junto com a entidade, por isso está na `persistence-adapter`.
- **Skill só de testes:** cada skill traz os testes da própria camada. Separar os testes deixaria fácil pular a etapa.
- **Skill de revisão:** virou o subagente `code-reviewer` (PR 5), porque a revisão funciona melhor sem o contexto de quem escreveu o código.
