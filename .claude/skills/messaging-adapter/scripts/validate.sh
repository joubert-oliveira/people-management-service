#!/usr/bin/env bash
# Validação da skill messaging-adapter: padrões de mensageria e ArchitectureTest.
# Uso: validate.sh [--static-only]   (--static-only pula o Gradle)
set -u
cd "${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel)}" || exit 1

MAIN=src/main/java/io/github/joubertoliveira/peoplemanagement
fail=0

# Imprime cada uso da anotação como arquivo:linha:texto, juntando as linhas até fechar os parênteses
# (o google-java-format quebra anotações longas em várias linhas).
annotation_uses() { # annotation_uses Nome diretório
  local files
  files=$(grep -rlE --include='*.java' "@$1([^A-Za-z]|$)" "$2" 2>/dev/null)
  [ -z "$files" ] && return
  # shellcheck disable=SC2086
  awk -v name="@$1" '
    FNR == 1 { open = 0 }
    !open && index($0, name) { open = 1; text = ""; start = FNR; depth = 0 }
    open {
      text = text " " $0
      depth += gsub(/\(/, "(") - gsub(/\)/, ")")
      if (depth <= 0) { print FILENAME ":" start ":" text; open = 0 }
    }' $files
}

report() { # report "descrição" "linhas"
  if [ -n "$2" ]; then
    echo "FALHA: $1"
    printf '%s\n' "$2" | sed 's/^/  /'
    fail=1
  fi
}

# Junta cada chamada de log, mesmo quebrada em várias linhas, e procura dado pessoal ou a mensagem
# inteira. `status.name()` é permitido: é o nome do enum, não da pessoa.
log_files=$(grep -rlE --include='*.java' 'log\.(trace|debug|info|warn|error)' "$MAIN" 2>/dev/null)
if [ -n "$log_files" ]; then
  # shellcheck disable=SC2086
  report "log com dado pessoal ou com a mensagem inteira (ADR-0009)" "$(awk '
    FNR == 1 { inlog = 0 }
    !inlog && /(^|[^A-Za-z0-9_])log\.(trace|debug|info|warn|error)[[:space:]]*\(/ { inlog = 1; stmt = ""; start = FNR }
    inlog {
      stmt = stmt " " $0
      if ($0 ~ /\);[[:space:]]*$/) {
        s = tolower(stmt)
        gsub(/status(\(\))?\.name\(\)/, "", s)
        if (s ~ /email|getname\(|fullname|\.name\(\)|payload\(\)[[:space:]]*[,)]|[(,][[:space:]]*(envelope|rawjson|json|message|payload|command|request)[[:space:]]*[,)]/)
          print FILENAME ":" start ":" stmt
        inlog = 0
      }
    }' $log_files)"
fi
report "@KafkaListener sem groupId explícito" \
  "$(annotation_uses KafkaListener "$MAIN" | grep -v 'groupId')"
report "consumidor fora de interfaces.messaging" \
  "$(grep -rlE --include='*.java' '@(KafkaListener|EventListener)' "$MAIN" 2>/dev/null | grep -v '/interfaces/messaging/')"

# Todo publicador de eventos declara o perfil em que vale.
for f in $(grep -rlE --include='*.java' 'implements[[:space:]]+EventPublisher' "$MAIN" 2>/dev/null); do
  grep -q '@Profile' "$f" || report "publicador sem @Profile (ADR-0012)" "$f"
done

if [ "${1:-}" != "--static-only" ]; then
  ./gradlew test --tests "*ArchitectureTest*" -q || fail=1
fi

[ "$fail" -eq 0 ] && echo "messaging-adapter: validação OK"
exit "$fail"
