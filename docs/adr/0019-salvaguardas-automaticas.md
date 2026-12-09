# ADR-0019: Salvaguardas automáticas no build e no CI

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

Skills ajudam, mas não impedem que um erro passe. O enunciado pede salvaguardas automáticas que impeçam pessoas e agentes de quebrar os padrões do projeto.

## Decisão

- Em `./gradlew check`: ArchUnit com as regras da seção 2 da spec; JaCoCo exigindo 80% de cobertura de linhas no total, sem contar a classe `main` e as classes de configuração; Spotless com google-java-format.
- GitHub Actions roda `./gradlew check` em todo PR, como check obrigatório no ruleset da `main`. O merge só acontece por PR.

## Consequências

- As travas valem para qualquer pessoa ou agente, na máquina local e no CI.
- O build fica mais lento.
- A cobertura global pode esconder uma camada mal coberta; o relatório do JaCoCo é conferido por camada nos PRs.
- O formatter impõe um estilo único, sem discussão.

## Como testar

Disponível a partir do PR 4.

1. Numa classe de `domain`, importe algo de `org.springframework` e rode `./gradlew check`. O build falha no ArchUnit. Desfaça.
2. Desalinhe a indentação de um arquivo Java e rode `./gradlew spotlessCheck`. Falha. Rode `./gradlew spotlessApply` e confira que o arquivo foi corrigido.
3. Comente os testes de uma classe de domínio e rode `./gradlew check`. Se a cobertura cair abaixo de 80%, o build falha na verificação do JaCoCo. Desfaça.
4. Abra um PR com uma dessas falhas. O CI fica vermelho e o GitHub bloqueia o merge.
