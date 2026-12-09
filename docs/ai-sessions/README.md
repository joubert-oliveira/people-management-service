# Sessões com agentes

Esta pasta guarda as sessões exportadas do trabalho com agentes de IA. Elas são a evidência de como o kit de skills e o agente foram usados para construir o sistema, e de onde o agente errou.

## Como exportar

- **Claude Code:** comando `/export` ao fim da sessão.
- **App do Claude (web ou desktop):** Settings > Privacy > Export data. O link chega por e-mail e expira em 24 horas. O arquivo traz todo o histórico da conta: extraia só a conversa da sessão.

## Nome dos arquivos

`AAAA-MM-DD_pr-NN_<assunto>.md`, por exemplo `2026-12-08_pr-01_planejamento.md`. Uma sessão que atende a mais de um PR usa o número do primeiro.

## Revisão antes do commit

Toda sessão é revisada manualmente antes de entrar no repositório. Substitua cada trecho removido por `[REDIGIDO: motivo]`, para que fique claro que houve remoção.

Remover ou substituir:

- [ ] caminhos absolutos da máquina local (trocar por `<repo>`);
- [ ] nome de usuário do sistema operacional;
- [ ] e-mails e telefones;
- [ ] tokens, chaves, senhas, connection strings e qualquer conteúdo de `.env`;
- [ ] códigos de verificação e links de autenticação;
- [ ] nomes de empresas e de pessoas que não aparecem no enunciado;
- [ ] qualquer dado pessoal real.

Manter, sem reescrever:

- os prompts na íntegra;
- as respostas e as ações do agente, inclusive os erros: eles são a matéria-prima das intervenções registradas no `AI_USAGE.md`.

A revisão remove dados; ela nunca corrige ou melhora o que o agente fez.
