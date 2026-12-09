#!/usr/bin/env bash
# Hook Stop: antes de o agente encerrar a tarefa, roda os testes unitários e de arquitetura
# (./gradlew test). Se falharem, impede o encerramento e devolve o erro ao agente (ADR-0018).
#
# Só roda quando há mudança não commitada no código ou no build; uma resposta que não mexeu em
# nada não paga o custo do Gradle.
#
# Não há proteção contra loop aqui de propósito: a decisão foi impedir o encerramento enquanto os
# testes falharem. O próprio Claude Code encerra o turno depois de 8 bloqueios seguidos sem que o
# agente use nenhuma ferramenta.
#
# Saída 0: nada mudou, ou os testes passaram. Saída 2: os testes falharam.

set -u

cat > /dev/null  # a entrada não é usada, mas precisa ser lida

cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0

changes="$(git status --porcelain -- src build.gradle.kts settings.gradle.kts gradle 2>/dev/null)"
[ -z "$changes" ] && exit 0

if ! output="$(./gradlew test -q 2>&1)"; then
  {
    echo "Os testes unitários ou de arquitetura falharam (./gradlew test). Corrija antes de encerrar a tarefa."
    printf '%s\n' "$output" | tail -n 40
  } >&2
  exit 2
fi

exit 0
