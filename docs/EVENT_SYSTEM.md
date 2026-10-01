# Sistema de eventos

O sistema é offline-first, orientado a dados e não depende do SDK EOS. O fluxo
principal é:

`EventDataProvider → EventManager → EventChallengeTracker → EventProgress → EventRewardProvider → UI`

## Componentes

- `systems/events/event_manager.gd`: Autoload de ciclo de vida, API pública,
  sinais, stacking e coordenação.
- `event_definition.gd`, `event_progress.gd`, `challenges/event_challenge.gd`
  e `rewards/event_reward.gd`: modelos tipados e serializáveis.
- `providers/local_event_data_provider.gd`: configuração empacotada em JSON.
- `providers/local_event_progress_provider.gd`: cache offline no `SaveService`.
- `rewards/reward_service.gd`: entrega local pelas economias e inventários já
  existentes.
- `time/local_time_provider.gd`: relógio do dispositivo usado no modo `LOCAL`.
- `sync/event_sync_manager.gd`: journal com `operation_id`, timestamp, revisão e
  merge monotônico para a futura fila híbrida.
- `ui/events/`: tela e cards; só consultam a API e reagem aos sinais.

O refresh de datas usa `Timer` de 30 segundos, sem trabalho em `_process()`.
Tracking ocorre apenas quando uma atividade é publicada, sem busca recorrente
na `SceneTree` e sem lógica sazonal na simulação.

## Configuração

Eventos ficam em `systems/events/data/events.json`. IDs de evento, desafio e
recompensa são estáveis e não derivam do texto visível. Datas usam ISO-8601 UTC.
Um evento inválido é recusado integralmente pelo provider.

O calendário do Halloween 2026 está explicitamente marcado como projeção, não
como anúncio oficial: 14/10/2026 a 04/11/2026. A janela segue o padrão oficial
do 8 Ball Pool observado de 2022 a 2025: 21 dias, sempre de quarta a quarta.
Quando houver anúncio oficial de 2026, somente o JSON e sua versão precisam ser
atualizados.

O evento `double_xp_saturday` usa recorrência semanal, sem data final: sábado,
20h–22h no horário de Brasília (`UTC−03:00`). A regra fica em
`rules.schedule`, com dia da semana e minutos desde meia-noite. O manager calcula
a próxima abertura/fechamento sem criar cópias do evento e sem processamento por
frame.

Modificadores terminados em `_multiplier` usam produto por padrão. Booleanos
usam OR e outros valores usam o evento de maior prioridade. Cada evento pode
declarar outra estratégia em `rules.modifier_stacking`: `multiply`, `add`,
`max`, `or` ou `override`.

Atividades aceitas pelo tracker inicial:

- `match_finished`: partidas jogadas, vitórias, bolas, sequência, vitória sem
  falta, conclusão de modalidade e pontuação;
- `ball_pocketed`, `box_opened` e `score_changed`: atualização granular quando
  esses sistemas publicarem suas atividades.

Uma publicação deve fornecer um `operation_id` estável. O manager cria um ID
escopado por evento e ignora repetições. Resgates usam
`event-reward:<event_id>:v<version>:<reward_id>` e são seguros contra retry.

## Persistência e recompensas

`SaveService.data.events.progress[event_id]` contém versão do schema/evento,
progresso, estado auxiliar, resgates, moeda, inventário de caixas, atualização,
revisão e journal. Tokens nunca entram na carteira normal.

Moedas reutilizam `SaveService.grant_coins`, XP reutiliza
`ProgressionManager`, cosméticos reutilizam `CosmeticManager` e tacos reutilizam
`GameContent`. Como o jogo ainda não possui abertura de caixas global, caixas
de evento permanecem em `event_inventory`; nenhum inventário paralelo de itens
normais foi criado.

## Debug

`EventManager.debug_tools` só existe quando `OS.is_debug_build()` é verdadeiro.
Ele permite forçar início/fim, limpar override, zerar progresso, completar
desafio, adicionar moeda, resgatar, simular data e recarregar JSON. A build de
release recebe `null` e as operações internas também verificam o modo debug.

## Fronteira EOS/backend

O manager recebe providers injetáveis para configuração, tempo, progresso,
recompensa e sincronização. `EOSEventDataProvider` aceita payload remoto já
autenticado e publica atualização por sinal; ele não importa o plugin EOS.
`ServerEventTimeProvider` ancora o relógio confiável em ticks monotônicos.

Migração futura por autoridade:

- `LOCAL`: providers locais atuais.
- `HYBRID`: manter `LocalEventProgressProvider` como cache e enviar o journal
  pelo `EventSyncManager`; aplicar a resposta com merge/revisão.
- `SERVER_AUTHORITATIVE`: injetar um `EventRewardProvider` que solicita e valida
  a operação no servidor antes da entrega local, além do relógio de servidor.

As APIs EOS devem existir somente nos adapters de transporte. `EventManager`,
desafios, rewards, UI e gameplay não devem importar nem chamar SDK EOS. Para
prêmios premium, a resposta do backend deverá ser a autoridade sobre
`operation_id`, inventário e saldo; o save local continuará sendo apenas cache.

## Verificação

```text
Godot --headless --path . --script res://tests/run_event_system_tests.gd
Godot --path . -- --visual-test-events --capture-ui
```

O primeiro cobre datas, tracking, idempotência, resgates, moeda isolada e
stacking simultâneo. O segundo usa a ferramenta debug para abrir o fluxo real
com Halloween ativo e dados reais dos três desafios.
