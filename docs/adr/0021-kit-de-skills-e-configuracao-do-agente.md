# ADR-0021: Kit de skills por camada e configuração do agente

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

O enunciado exige skills reutilizáveis que construam partes relevantes do sistema, e trata a escolha e o recorte delas como parte da avaliação. As opções de recorte eram por camada, por fatia vertical ou um híbrido com uma skill orquestradora.

## Decisão

- Skills por camada em `.claude/skills/<nome>/SKILL.md`: `domain-model`, `application-use-case`, `persistence-adapter`, `rest-adapter` e `messaging-adapter`.
- Cada skill tem instruções, exemplo de código de referência, checklist de verificação e script de validação.
- As skills são criadas no PR 6, antes da primeira feature; a ordem de uso numa feature nova fica no `CLAUDE.md`.
- Configuração do agente: `CLAUDE.md`; permissões em `.claude/settings.json`; hooks para formatar após cada edição, rodar `./gradlew test` ao fim da tarefa e bloquear arquivos sensíveis; e um subagente revisor que confere a saída contra a spec e os ADRs.

## Consequências

- Cada skill é pequena, focada numa camada e reaproveitável em qualquer agregado.
- Sem orquestradora, a sequência entre as skills depende do `CLAUDE.md`.
- As cinco skills precisam acompanhar os ADRs: toda mudança num ADR revisa as skills afetadas.

## Como testar

Disponível a partir do PR 5 (agente) e PR 6 (skills).

1. Confira que as cinco pastas existem em `.claude/skills/`, cada uma com `SKILL.md`, exemplo, checklist e script.
2. Depois de gerar código com uma skill, rode o script de validação dela. Passa.
3. Na descrição dos PRs 7 em diante, confira qual skill gerou cada parte.
4. Peça ao subagente revisor para revisar um diff com uma violação plantada (por exemplo, `@Entity` no domínio). Ele aponta a violação.
