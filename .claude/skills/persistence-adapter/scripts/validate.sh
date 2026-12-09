#!/usr/bin/env bash
# Validação da skill persistence-adapter: migrations, entidades, mappers, adaptadores e ArchitectureTest.
# Uso: validate.sh [--static-only]   (--static-only pula o Gradle)
set -u
cd "${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel)}" || exit 1

MAIN=src/main/java/io/github/joubertoliveira/peoplemanagement
PERSIST=$MAIN/infrastructure/persistence
MIGRATIONS=src/main/resources/db/migration
fail=0

report() { # report "descrição" "linhas"
  if [ -n "$2" ]; then
    echo "FALHA: $1"
    printf '%s\n' "$2" | sed 's/^/  /'
    fail=1
  fi
}

# Migrations: nome e SQL portável.
if [ -d "$MIGRATIONS" ]; then
  report "migration fora do padrão V<n>__<descricao_em_snake_case>.sql" \
    "$(find "$MIGRATIONS" -type f ! -name '.gitkeep' | grep -vE '/V[0-9]+__[a-z0-9_]+\.sql$')"
  report "SQL que não roda igual no PostgreSQL e no H2 (ADR-0013)" \
    "$(grep -rniE --include='*.sql' 'jsonb|[^a-z_]serial[^a-z_]|bigserial|::|on conflict' "$MIGRATIONS" 2>/dev/null)"
fi

# Entidades JPA só em infrastructure.persistence.entity, sem relacionamento entre agregados.
report "@Entity fora de infrastructure.persistence.entity" \
  "$(grep -rlE --include='*.java' '^@Entity' "$MAIN" 2>/dev/null | grep -v '/infrastructure/persistence/entity/')"
report "relacionamento JPA entre agregados; referencie por id (ADR-0004)" \
  "$(grep -rnE --include='*.java' '@(ManyToOne|OneToMany|ManyToMany|OneToOne)' "$PERSIST" 2>/dev/null)"

# Adaptadores gravam com saveAndFlush.
report "adaptador grava com save; use saveAndFlush (ADR-0022)" \
  "$(grep -rnE --include='*.java' '[A-Za-z_]\.save[[:space:]]*\(' "$PERSIST/adapter" 2>/dev/null)"

# Todo mapper tem teste.
if [ -d "$PERSIST/mapper" ]; then
  for f in "$PERSIST"/mapper/*Mapper.java; do
    [ -e "$f" ] || continue
    name="$(basename "$f" .java)"
    [ -n "$(find src/test/java -name "${name}Test.java" 2>/dev/null)" ] || report "mapper sem teste de ida e volta" "$f"
  done
fi

# O schema é do Flyway.
report "ddl-auto diferente de validate" \
  "$(grep -rnE 'ddl-auto:[[:space:]]*(create|create-drop|update|none)' src/main/resources 2>/dev/null)"

if [ "${1:-}" != "--static-only" ]; then
  ./gradlew test --tests "*ArchitectureTest*" -q || fail=1
fi

[ "$fail" -eq 0 ] && echo "persistence-adapter: validação OK"
exit "$fail"
