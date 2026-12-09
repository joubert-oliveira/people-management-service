#!/usr/bin/env bash
# Validação da skill domain-model: padrões proibidos no domínio e ArchitectureTest.
# Uso: validate.sh [--static-only]   (--static-only pula o Gradle)
set -u
cd "${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel)}" || exit 1

DOMAIN=src/main/java/io/github/joubertoliveira/peoplemanagement/domain
fail=0

check() { # check "descrição" padrão-ERE
  local hits
  hits="$(grep -rnE --include='*.java' "$2" "$DOMAIN" 2>/dev/null)"
  if [ -n "$hits" ]; then
    echo "FALHA: $1"
    printf '%s\n' "$hits" | sed 's/^/  /'
    fail=1
  fi
}

check "domínio importa framework (ADR-0001)" \
  '^import (static )?(org\.springframework|jakarta\.|javax\.persistence|org\.hibernate|com\.fasterxml|tools\.jackson|lombok)'
check "setter público no domínio; use métodos de negócio" \
  'public[[:space:]]+void[[:space:]]+set[A-Z][A-Za-z0-9]*[[:space:]]*\('
check "domínio lê o relógio; receba o instante por parâmetro" \
  '(Instant|LocalDateTime|LocalDate|OffsetDateTime|ZonedDateTime)\.now[[:space:]]*\(|Clock\.system'
check "anotação JPA no domínio (ADR-0004)" \
  '@(Entity|Table|Column|Id|Embeddable)([^A-Za-z]|$)'

if [ "${1:-}" != "--static-only" ]; then
  ./gradlew test --tests "*ArchitectureTest*" -q || fail=1
fi

[ "$fail" -eq 0 ] && echo "domain-model: validação OK"
exit "$fail"
