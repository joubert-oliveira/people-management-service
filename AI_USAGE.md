# AI_USAGE: diário de engenharia com agentes

A documentação do kit de skills descreve o desenho. Este diário registra o que aconteceu de fato. Ele é atualizado em todo PR, não no fim.

> Rascunho inicial preparado pelo agente no PR 1. Trechos marcados com _(preencher)_ dependem do autor.

## 1. Setup

| Ferramenta e modelo | Uso | Por quê |
|---|---|---|
| Claude (app desktop), Claude Opus 5.5 | Leitura do enunciado, planejamento em rodadas de perguntas, configuração do GitHub pelo navegador integrado, fundação do repositório (PR 1) | _(preencher)_ |
| Claude Code, modelo _(preencher)_ | Desenvolvimento a partir do PR 2 | _(preencher)_ |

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

**Como foi o início, antes das skills:** os PRs 1 a 5 (fundação, PRD, spec e ADRs, esqueleto com salvaguardas, configuração do agente) são feitos sem skills. As skills são criadas no PR 6, antes da primeira feature (PR 7), porque o enunciado exige que elas construam partes do sistema.

## 3. Decisões

| Nº | Decisão | O que o agente sugeriu | O que eu decidi | Por quê | Referência |
|---|---|---|---|---|---|
| D1 | Como tratar as ambiguidades do enunciado | Listou três caminhos sem recomendar: decidir e documentar, perguntar ao banco só o crítico, perguntar tudo antes | Decidir e documentar as premissas no PRD | _(preencher)_ | `docs/prd.md` (PR 2) |
| D2 | Quando criar as skills | Construir primeiro uma fatia (Department ou Position) sem skills, revisada linha a linha, e extrair as skills dela | Criar as skills antes das features; o esqueleto do projeto vem antes das skills, sem skill | O enunciado exige que as skills construam partes do sistema | `CLAUDE.md` (ordem de trabalho) |
| D3 | Como evidenciar o uso do agente | Exportar as sessões, revisá-las e salvá-las em `docs/ai-sessions/` | Não exportar sessões; a evidência fica nos PRs e commits, indexados em `docs/ai-sessions/README.md` | _(preencher)_ | `docs/ai-sessions/README.md` |

As decisões de negócio e de arquitetura tomadas nas rodadas de perguntas de 08/12 entram nesta tabela junto com o PRD (PR 2) e os ADRs (PR 3), cada uma com a sua referência.

## 4. Intervenções (mínimo 5)

| # | O que o agente fez | Como detectei | Como corrigi | O que mudou para não se repetir |
|---|---|---|---|---|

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
| PR 1: fundação | 08/12 22:51 | _(preencher)_ | |

- Tempo total aproximado: _(preencher no fim)_
- Percentual estimado de código escrito por agentes: _(preencher no fim)_
- Custo estimado: _(preencher no fim)_

## 10. O que eu faria diferente

_(preencher no fim)_
