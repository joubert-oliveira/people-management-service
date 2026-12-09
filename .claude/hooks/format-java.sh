#!/usr/bin/env bash
# Hook PostToolUse: formata com o Spotless (google-java-format) o arquivo Java que o agente acabou de
# criar ou editar. Formata só esse arquivo, pelo "IDE hook" do Spotless, para ser rápido (ADR-0019).
#
# Saída 0: formatado, ou o arquivo não é Java.
# Saída 2: o Spotless não conseguiu formatar (em geral, erro de sintaxe). A mensagem em stderr
# volta para o agente; a edição já aconteceu.

set -u

input="$(cat)"

# Caminho do arquivo editado, sem depender de jq. No Windows ele chega com barras invertidas,
# escapadas no JSON (\\), e aqui voltam a ser barras simples.
file="$(printf '%s' "$input" \
  | grep -oE '"file_path"[[:space:]]*:[[:space:]]*"([^"\\]|\\.)*"' \
  | head -n 1 \
  | sed -E 's/^"file_path"[[:space:]]*:[[:space:]]*"//; s/"$//; s/\\\\/\\/g')"

case "$file" in
  *.java) ;;
  *) exit 0 ;;
esac

cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0

if ! output="$(./gradlew spotlessApply -q "-PspotlessIdeHook=$file" 2>&1)"; then
  {
    echo "O Spotless não conseguiu formatar $file. Verifique a sintaxe do arquivo."
    printf '%s\n' "$output" | tail -n 20
  } >&2
  exit 2
fi

exit 0
