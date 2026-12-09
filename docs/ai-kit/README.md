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
| Skills | `.claude/skills/` | Padrões de cada camada (PR 6) |
| Política de dados | [`data-policy.md`](data-policy.md) | O que nunca pode chegar ao modelo e como isso é garantido |

As travas do build e do CI (ArchUnit, JaCoCo, Spotless e o CI obrigatório na `main`) não fazem parte do kit, mas valem para o agente do mesmo jeito: são elas que pegam o que escapar das instruções.

## Fluxo de uma tarefa com o agente

1. O agente lê o `CLAUDE.md` ao iniciar e consulta o PRD, a spec e os ADRs do assunto.
2. Para uma feature, usa as skills na ordem do `CLAUDE.md` (a partir do PR 6).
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

_(PR 6: para cada skill, o problema que resolve, por que tem esse recorte, como se liga às outras e aos ADRs, e como evolui. Também as skills consideradas e não criadas.)_
