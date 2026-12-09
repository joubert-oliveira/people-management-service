# ADR-0010: Outbox transacional com relay por polling

- **Status:** Aceito
- **Data:** 09/12/2026

## Contexto

Publicar no Kafka depois do commit perde o evento se o processo cair entre o commit e o envio; publicar antes pode anunciar algo que não foi salvo. O Outbox é diferencial no enunciado. As opções eram Outbox com polling, Outbox com CDC (Debezium) ou publicar após o commit.

## Decisão

- Tabela `outbox_events`, gravada na mesma transação do agregado.
- Um relay `@Scheduled` (intervalo padrão de 1 s, lotes de 100, ambos configuráveis) lê os eventos pendentes em ordem de `occurred_at`, publica pela porta `EventPublisher` e espera a confirmação.
- Com sucesso, preenche `published_at`. Com falha, incrementa `attempts`, guarda `last_error` e encerra o lote, para não publicar fora de ordem.
- A entrega é pelo menos uma vez.

## Consequências

- Nenhum evento é perdido, e nenhum evento é publicado sem que a mudança tenha sido salva.
- O evento pode levar até cerca de 1 s para sair.
- Uma queda entre publicar e marcar o evento faz ele sair de novo; por isso os consumidores são idempotentes (ADR-0011).
- O relay assume uma única instância da aplicação (spec, PT-04).

## Como testar

Disponível a partir do PR 10 (gravação) e PR 11 (relay).

1. Rode o teste de integração do Outbox: ele cria um colaborador e confere, antes do relay rodar, uma linha em `outbox_events` com `published_at` nulo; depois do relay, `published_at` preenchido e a mensagem no tópico.
2. Com a aplicação no perfil padrão, pare o Kafka (`docker compose stop kafka`) e crie um colaborador. A resposta é 201, e o evento fica pendente em `outbox_events` com `attempts` subindo.
3. Suba o Kafka de novo (`docker compose start kafka`). Em poucos segundos o evento é publicado e `published_at` é preenchido.
4. Rode o teste que simula falha ao gravar no Outbox. Nenhum colaborador é salvo.
