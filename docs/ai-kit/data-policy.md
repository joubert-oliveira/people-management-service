# Política de dados: o que nunca chega ao modelo

Tudo o que o agente lê, seja arquivo, saída de comando ou página web, vai para o contexto do modelo e sai da máquina de quem trabalha. Num banco, isso define o que o agente pode ou não tocar.

## Categorias proibidas

| Categoria | Exemplos | Por quê |
|---|---|---|
| Segredos e credenciais | Senhas, tokens, chaves de API, certificados e chaves privadas, connection strings com senha, conteúdo de `.env` | Um segredo exposto dá acesso a sistemas; rotacionar depois é caro e nem sempre possível |
| Dados pessoais reais | Nome, CPF, e-mail, telefone, salário, dados de saúde e afastamentos de pessoas reais | São protegidos pela LGPD, e o serviço lida justamente com dados de colaboradores |
| Dados e logs de produção | Dumps de banco, exportações, logs e mensagens de filas de ambientes reais | Carregam dados pessoais e segredos misturados, sem controle do que há dentro |
| Informação interna do banco | Nomes de sistemas internos, endereços de rede, código proprietário de outros projetos | Expõem a infraestrutura e não pertencem a este serviço |

## Como a política é garantida

| Camada | O que cobre | Onde |
|---|---|---|
| Instrução ao agente | Todas as categorias | `CLAUDE.md` |
| Regras de permissão | Leitura de `.env`, chaves, certificados e `secrets/` pelas ferramentas de arquivo e por comandos como `cat` | `.claude/settings.json` |
| Hook de segredos | Os mesmos arquivos acessados por qualquer comando, e comandos que exibem variáveis de ambiente | `.claude/hooks/block-sensitive-files.sh` |
| Revisor | Dados que parecem reais em testes e exemplos, dados pessoais em logs e respostas de erro, segredos no código | `.claude/agents/code-reviewer.md` |
| Dados fictícios | Testes, exemplos e documentação usam só dados inventados, com e-mails em `@example.com` | Regra do projeto, conferida pelo revisor |
| Logs e erros sem dados pessoais | Os consumidores registram só ids, tipo e status; erros não repetem o que foi enviado | ADR-0009 e ADR-0015 |
| Repositório | `.env` e chaves no `.gitignore`; secret scanning e push protection ligados no GitHub | `.gitignore`, configuração do GitHub |

## Limites

- O hook e as regras reconhecem segredos pelo nome e pela extensão do arquivo. Uma senha guardada num arquivo de nome comum passa despercebida.
- Dados de produção e informação interna não têm como ser detectados automaticamente. A regra vale pela disciplina de quem trabalha: nunca colar esse tipo de conteúdo no chat, nem deixá-lo em arquivos do repositório.
- A política vale para o que o agente lê. O que a pessoa cola na conversa chega ao modelo do mesmo jeito.

## Se algo vazar

1. Pare a sessão.
2. Se for um segredo, revogue ou troque a credencial imediatamente. Apagar do histórico não basta.
3. Registre o ocorrido e a correção no `AI_USAGE.md` (seção 4) e reforce a camada que falhou.
