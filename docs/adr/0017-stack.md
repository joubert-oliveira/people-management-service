# ADR-0017: Java 21, Spring Boot 4.2 e Gradle com Kotlin DSL

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

O enunciado pede Java com Spring Boot, sem fixar versões nem ferramenta de build. A linha 3.5 do Spring Boot saiu do suporte open source em junho de 2026, e a 4.2 é a versão estável mais recente. O IntelliJ do autor já está configurado com Java 21.

## Decisão

- Java 21 (LTS).
- Spring Boot 4.2.
- Gradle com Kotlin DSL, com o wrapper versionado no repositório.

## Consequências

- Versões com suporte e build tipado, com autocompletar na IDE.
- O Spring Boot 4.2 é recente. A compatibilidade do springdoc e das outras bibliotecas precisa ser confirmada no PR 4, antes de qualquer feature.
- Quem está acostumado com Maven precisa se adaptar ao Kotlin DSL.

## Como testar

Disponível a partir do PR 4.

1. `java -version` mostra a versão 21.
2. `./gradlew dependencies --configuration runtimeClasspath | grep "spring-boot:"` mostra versões 4.2.x.
3. Num clone limpo, `./gradlew build` passa.
