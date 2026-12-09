import org.springframework.boot.gradle.plugin.SpringBootPlugin

plugins {
    java
    jacoco
    id("org.springframework.boot") version "4.2.0"
    id("com.diffplug.spotless") version "8.11.0"
}

group = "io.github.joubertoliveira"
version = "0.0.1-SNAPSHOT"
description = "Serviço de Gente & Gestão: colaboradores, departamentos, cargos e eventos"

java {
    toolchain {
        languageVersion = JavaLanguageVersion.of(21)
    }
}

repositories {
    mavenCentral()
}

dependencies {
    implementation(platform(SpringBootPlugin.BOM_COORDINATES))

    implementation("org.springframework.boot:spring-boot-starter-webmvc")
    implementation("org.springframework.boot:spring-boot-starter-validation")
    implementation("org.springframework.boot:spring-boot-starter-data-jpa")
    implementation("org.springframework.boot:spring-boot-starter-flyway")
    implementation("org.flywaydb:flyway-database-postgresql")
    implementation("org.springdoc:springdoc-openapi-starter-webmvc-ui:3.2.0")

    runtimeOnly("org.postgresql:postgresql")
    runtimeOnly("com.h2database:h2")

    testImplementation("org.springframework.boot:spring-boot-starter-test")
    testImplementation("org.springframework.boot:spring-boot-starter-webmvc-test")
    testImplementation("org.springframework.boot:spring-boot-starter-data-jpa-test")
    testImplementation("org.springframework.boot:spring-boot-testcontainers")
    testImplementation("org.testcontainers:testcontainers-junit-jupiter")
    testImplementation("org.testcontainers:testcontainers-postgresql")
    testImplementation("com.tngtech.archunit:archunit:1.5.1")
    testRuntimeOnly("org.junit.platform:junit-platform-launcher")
}

// Testes unitários e de arquitetura: rápidos, sem Docker. É o que o hook do agente roda (ADR-0018).
tasks.test {
    useJUnitPlatform {
        excludeTags("integration")
    }
}

// Testes de integração: marcados com @Tag("integration"); sobem containers (ADR-0018).
val integrationTest = tasks.register<Test>("integrationTest") {
    description = "Roda os testes de integração (marcados com @Tag(\"integration\"))."
    group = LifecycleBasePlugin.VERIFICATION_GROUP
    testClassesDirs = sourceSets.test.get().output.classesDirs
    classpath = sourceSets.test.get().runtimeClasspath
    useJUnitPlatform {
        includeTags("integration")
    }
    shouldRunAfter(tasks.test)
}

// Cobertura: 80% de linhas no total, sem a classe main e as classes de configuração (ADR-0019).
val coverageExclusions = listOf(
    "**/PeopleManagementServiceApplication*",
    "**/infrastructure/config/**",
)
val coverageClasses = sourceSets.main.get().output.classesDirs.asFileTree.matching {
    exclude(coverageExclusions)
}
val coverageData = fileTree(layout.buildDirectory.dir("jacoco")) {
    include("*.exec")
}

tasks.jacocoTestReport {
    dependsOn(tasks.test, integrationTest)
    executionData.setFrom(coverageData)
    classDirectories.setFrom(coverageClasses)
    reports {
        xml.required = true
        html.required = true
    }
}

tasks.jacocoTestCoverageVerification {
    dependsOn(tasks.test, integrationTest)
    executionData.setFrom(coverageData)
    classDirectories.setFrom(coverageClasses)
    violationRules {
        rule {
            limit {
                counter = "LINE"
                value = "COVEREDRATIO"
                minimum = "0.80".toBigDecimal()
            }
        }
    }
}

tasks.check {
    dependsOn(integrationTest, tasks.jacocoTestCoverageVerification, tasks.jacocoTestReport)
}

// Formatação: google-java-format, verificada no check (ADR-0019).
spotless {
    java {
        target("src/**/*.java")
        googleJavaFormat()
        removeUnusedImports()
        trimTrailingWhitespace()
        endWithNewline()
    }
}

tasks.bootJar {
    archiveFileName = "app.jar"
}

tasks.jar {
    enabled = false
}
