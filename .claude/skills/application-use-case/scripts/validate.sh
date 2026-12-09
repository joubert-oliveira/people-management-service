#!/usr/bin/env bash
# Validação da skill application-use-case: padrões proibidos na aplicação e ArchitectureTest.
# Uso: validate.sh [--static-only]   (--static-only pula o Gradle)
set -u
cd "${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel)}" || exit 1

APP=src/main/java/io/github/joubertoliveira/peoplemanagement/application
fail=0

report() { # report "descrição" "linhas"
  if [ -n "$2" ]; then
    echo "FALHA: $1"
    printf '%s\n' "$2" | sed 's/^/  /'
    fail=1
  fi
}

report "aplicação importa JPA, web, Kafka ou Spring Data (ADR-0003)" \
  "$(grep -rnE --include='*.java' '^import (static )?(jakarta\.persistence|org\.springframework\.(web|kafka|data))' "$APP" 2>/dev/null)"
report "aplicação importa infrastructure ou interfaces (ADR-0001)" \
  "$(grep -rnE --include='*.java' '^import (static )?io\.github\.joubertoliveira\.peoplemanagement\.(infrastructure|interfaces)\.' "$APP" 2>/dev/null)"
report "relógio lido direto; use o Clock injetado" \
  "$(grep -rnE --include='*.java' '(Instant|LocalDateTime|LocalDate|OffsetDateTime|ZonedDateTime)\.now[[:space:]]*\([[:space:]]*\)' "$APP" 2>/dev/null)"

# Toda classe concreta em application/service precisa de @Service e de @Transactional.
if [ -d "$APP/service" ]; then
  for f in $(grep -rlE --include='*.java' '^public (final )?class ' "$APP/service" 2>/dev/null); do
    grep -q '@Service' "$f" || report "implementação sem @Service" "$f"
    grep -q '@Transactional' "$f" || report "implementação sem @Transactional" "$f"
  done
fi

if [ "${1:-}" != "--static-only" ]; then
  ./gradlew test --tests "*ArchitectureTest*" -q || fail=1
fi

[ "$fail" -eq 0 ] && echo "application-use-case: validação OK"
exit "$fail"
