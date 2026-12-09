package io.github.joubertoliveira.peoplemanagement.architecture;

import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.classes;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.noClasses;

import com.tngtech.archunit.core.domain.JavaClasses;
import com.tngtech.archunit.core.importer.ClassFileImporter;
import com.tngtech.archunit.core.importer.ImportOption;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

/**
 * Regras de dependência entre as camadas (spec, seção 2; ADR-0001, ADR-0003 e ADR-0019).
 *
 * <p>Enquanto as camadas não têm classes, as regras não têm o que verificar. Por isso usam {@code
 * allowEmptyShould(true)}, que deve sair no PR 7, quando todas as camadas tiverem código.
 */
class ArchitectureTest {

  private static final String BASE = "io.github.joubertoliveira.peoplemanagement";
  private static final String DOMAIN = BASE + ".domain..";
  private static final String APPLICATION = BASE + ".application..";
  private static final String INFRASTRUCTURE = BASE + ".infrastructure..";
  private static final String INTERFACES = BASE + ".interfaces..";

  private static JavaClasses productionClasses;

  @BeforeAll
  static void importProductionClasses() {
    productionClasses =
        new ClassFileImporter()
            .withImportOption(ImportOption.Predefined.DO_NOT_INCLUDE_TESTS)
            .importPackages(BASE);
  }

  @Test
  @DisplayName("domain não depende de application, infrastructure nem interfaces")
  void domainDoesNotDependOnOtherLayers() {
    noClasses()
        .that()
        .resideInAPackage(DOMAIN)
        .should()
        .dependOnClassesThat()
        .resideInAnyPackage(APPLICATION, INFRASTRUCTURE, INTERFACES)
        .allowEmptyShould(true)
        .check(productionClasses);
  }

  @Test
  @DisplayName("domain não depende de nenhum framework")
  void domainIsFrameworkFree() {
    noClasses()
        .that()
        .resideInAPackage(DOMAIN)
        .should()
        .dependOnClassesThat()
        .resideInAnyPackage(
            "org.springframework..",
            "jakarta..",
            "javax.persistence..",
            "org.hibernate..",
            "com.fasterxml..",
            "tools.jackson..",
            "lombok..")
        .allowEmptyShould(true)
        .check(productionClasses);
  }

  @Test
  @DisplayName("application depende só de domain")
  void applicationDependsOnlyOnDomain() {
    noClasses()
        .that()
        .resideInAPackage(APPLICATION)
        .should()
        .dependOnClassesThat()
        .resideInAnyPackage(INFRASTRUCTURE, INTERFACES)
        .allowEmptyShould(true)
        .check(productionClasses);
  }

  @Test
  @DisplayName("application não usa JPA, web, Kafka nem Spring Data")
  void applicationDoesNotUseInfrastructureFrameworks() {
    noClasses()
        .that()
        .resideInAPackage(APPLICATION)
        .should()
        .dependOnClassesThat()
        .resideInAnyPackage(
            "jakarta.persistence..",
            "org.springframework.web..",
            "org.springframework.kafka..",
            "org.springframework.data..")
        .allowEmptyShould(true)
        .check(productionClasses);
  }

  @Test
  @DisplayName("infrastructure não depende de interfaces")
  void infrastructureDoesNotDependOnInterfaces() {
    noClasses()
        .that()
        .resideInAPackage(INFRASTRUCTURE)
        .should()
        .dependOnClassesThat()
        .resideInAPackage(INTERFACES)
        .allowEmptyShould(true)
        .check(productionClasses);
  }

  @Test
  @DisplayName("interfaces depende só de application")
  void interfacesDependsOnlyOnApplication() {
    noClasses()
        .that()
        .resideInAPackage(INTERFACES)
        .should()
        .dependOnClassesThat()
        .resideInAnyPackage(DOMAIN, INFRASTRUCTURE)
        .allowEmptyShould(true)
        .check(productionClasses);
  }

  @Test
  @DisplayName("entidades JPA ficam em infrastructure.persistence")
  void jpaEntitiesLiveInInfrastructurePersistence() {
    classes()
        .that()
        .areAnnotatedWith("jakarta.persistence.Entity")
        .should()
        .resideInAPackage(BASE + ".infrastructure.persistence..")
        .allowEmptyShould(true)
        .check(productionClasses);
  }
}
