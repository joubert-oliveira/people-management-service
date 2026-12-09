#!/usr/bin/env bash
# Hook PreToolUse: impede o agente de acessar arquivos de segredo e de exibir variáveis de ambiente.
#
# É a segunda camada de proteção. A primeira são as regras Read(...) de .claude/settings.json,
# que o Claude Code aplica às ferramentas de arquivo e a comandos que ele reconhece (cat, head, sed...).
# Este hook cobre o que essas regras não analisam, como `python -c "open('.env')"`, `git show HEAD:.env`
# ou `printenv`.
#
# Lê da entrada padrão o JSON da chamada e examina só os campos de caminho e de comando, nunca o
# conteúdo escrito em um arquivo. Não depende de jq, para rodar no Git Bash do Windows sem instalação extra.
#
# `env` só é bloqueado quando é o próprio comando (início, ou depois de ; & | ou parênteses),
# para não pegar argumentos como `ls env`.
#
# Saída 0: libera. Saída 2: bloqueia, e a mensagem em stderr volta para o agente.

set -u

input="$(cat)"

# Valores dos campos que carregam caminhos ou comandos.
fields="$(printf '%s' "$input" \
  | grep -oE '"(file_path|path|notebook_path|glob|pattern|command)"[[:space:]]*:[[:space:]]*"([^"\\]|\\.)*"' \
  || true)"

[ -z "$fields" ] && exit 0

# Modelos de .env podem ser lidos e versionados.
checked="$(printf '%s' "$fields" | sed -E 's/\.env\.(example|sample|template)//g')"

sensitive_paths='\.env([^[:alnum:]_]|$)|\.envrc|\.(pem|key|p12|pfx|jks|keystore|ppk)([^[:alnum:]_]|$)|id_(rsa|dsa|ecdsa|ed25519)|\.git-credentials|\.netrc|\.pgpass|credentials\.json|(^|[/\\"])(\.ssh|\.aws|\.gnupg|secrets)([/\\"]|$)'
env_dump='(^|[";&|( ])printenv([^[:alnum:]_]|$)|(^|[";&|(][[:space:]]*)env[[:space:]]*($|[";&|)])'

if printf '%s' "$checked" | grep -qiE "$sensitive_paths|$env_dump"; then
  echo "Bloqueado pelo hook block-sensitive-files: este projeto não permite que o agente acesse .env, chaves, certificados, credenciais ou variáveis de ambiente. Use .env.example ou dados fictícios; se precisar de um valor, peça ao autor." >&2
  exit 2
fi

exit 0
