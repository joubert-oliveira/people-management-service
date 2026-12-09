# Evidências de uso de agentes

As sessões com o agente não são exportadas. A evidência de como o agente e o kit de skills construíram o sistema fica nos pull requests e nos commits, e esta pasta reúne o índice dessa evidência.

## Índice por PR

Uma linha por PR, atualizada no próprio PR.

| PR | Fase | Quem produziu (skill, agente livre, eu, ambos) | Commits relevantes |
|---|---|---|---|
| 1 | Fundação do repositório | Agente livre, com revisão minha antes do commit | `9309fd9`, `bfc8921` (merge `414ad17`) |
| 2 | PRD | Ambos: o agente perguntou as pendências e redigiu; eu decidi e revisei | `78436b4` (merge `a20405b`) |
| 3 | Spec e ADRs | Ambos: o agente perguntou e redigiu a spec e os ADRs; eu decidi e revisei | `432696a`, `9515735`, `0a05672`, `752da38`, `f41b3e1` (merge `9d599b6`) |
| 4 | Esqueleto e salvaguardas | Agente livre; build rodado e revisado por mim | `41c5d5c`, `613c8d3`, `e855177`, `6521205`, `5066483`, `18fca2f` (merge `10098f0`) |
| 5 | Configuração do agente | Agente livre, com revisão minha | `c913d42`, `792d021`, `d001f49`, `ad2cc90`, `4282e6e` (merge `3ac683e`) |
| 6 | Kit de skills v1 | Ambos: eu decidi os pontos em aberto; o agente redigiu as skills e os ADRs 0022 e 0023 e testou os scripts; eu revisei | _(preencher após o merge)_ |

## O que cada PR precisa mostrar

Na descrição do PR:

- a fase do plano e a seção da spec ou o ADR que ele implementa;
- qual skill ou agente produziu cada parte;
- o que foi corrigido à mão e por quê (vira intervenção no `AI_USAGE.md`);
- como o resultado foi verificado.

Nos commits:

- mensagens no padrão Conventional Commits, uma mudança lógica por commit;
- correções feitas à mão sobre a saída do agente em commits separados, para que o histórico mostre o que o agente entregou e o que foi ajustado.

## O que nunca entra em PR, commit ou nesta pasta

- caminhos absolutos da máquina local e nome de usuário do sistema operacional;
- e-mails e telefones;
- tokens, chaves, senhas, connection strings e qualquer conteúdo de `.env`;
- códigos de verificação e links de autenticação;
- nomes de empresas e de pessoas que não aparecem no enunciado;
- qualquer dado pessoal real.
