#!/usr/bin/env bash
# Validação da skill rest-adapter: padrões da camada REST e ArchitectureTest.
# Uso: validate.sh [--static-only]   (--static-only pula o Gradle)
set -u
cd "${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel)}" || exit 1

INTERFACES=src/main/java/io/github/joubertoliveira/peoplemanagement/interfaces
REST=$INTERFACES/rest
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

report "rota fora de /api/v1 (ADR-0014)" \
  "$(annotation_uses RequestMapping "$REST" | grep -v '"/api/v1/')"
report "@RequestBody sem @Valid" \
  "$(grep -rnE --include='*.java' '@RequestBody' "$REST" 2>/dev/null | grep -v '@Valid')"
report "interfaces importa o domínio (ADR-0003, ADR-0022)" \
  "$(grep -rnE --include='*.java' '^import (static )?io\.github\.joubertoliveira\.peoplemanagement\.domain\.' "$INTERFACES" 2>/dev/null)"
report "controller depende da implementação; use a porta de entrada (application.port.in)" \
  "$(grep -rnE --include='*.java' '^import io\.github\.joubertoliveira\.peoplemanagement\.application\.service\.' "$INTERFACES" 2>/dev/null)"

if [ "${1:-}" != "--static-only" ]; then
  ./gradlew test --tests "*ArchitectureTest*" -q || fail=1
fi

[ "$fail" -eq 0 ] && echo "rest-adapter: validação OK"
exit "$fail"
