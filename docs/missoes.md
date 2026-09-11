# Missões e conquistas

O sistema é aditivo e reutiliza `SaveService`, `ProgressionManager`, `CosmeticManager` e os eventos de encerramento das partidas. Não cria moeda, inventário, loja, backend ou polling por frame.

## Conteúdo e geração

- Biblioteca curada: 56 missões diárias, 45 semanais, 32 mensais e 107 conquistas.
- Conquistas: famílias com marcos progressivos, objetivos próprios de cada modo e dez feitos secretos.
- Gerador controlado: 13 objetivos, 14 contextos, quatro restrições e três dificuldades. Há 2.025 combinações semanticamente válidas dentro de um espaço de 2.184 combinações.
- Rotação ativa: quatro diárias, quatro semanais e três mensais. Cada rotação combina conteúdo curado e gerado; conquistas são permanentes.
- Antirrepetição: IDs, assinaturas semânticas, combinações, objetivos concluídos, tags de comportamento, dificuldades e tipos de recompensa ficam no histórico. Trocar somente o número não cria outra assinatura semântica.
- Diversidade: precisão, controle da branca, posicionamento, séries, consistência, tabelas, efeito, potência, saída, finalização, defesa, risco, estratégia, recuperação, pressão, vitórias, exploração de modos e objetivos compostos.

As missões geradas passam por regras explícitas de compatibilidade. Por exemplo, o Circuito Infinito não recebe objetivos de saída tradicional, e objetivos defensivos não são combinados com uma exigência de vitória quando isso produziria uma proposta incoerente.

## Progresso, recompensa e persistência

`MissionMatchTracker` agrega eventos enquanto a partida acontece e produz um único snapshot ao final. Ele registra tacadas legais, faltas, branca encaçapada, tacadas de pontuação, séries, múltiplas bolas, tabelas e rotas indiretas, força, efeito, posição final da branca, saídas, produção de cada lado e recuperação. O trabalho acontece nos eventos já existentes de tacada, colisão e caçapa; não há busca recorrente na árvore nem atualização de HUD por frame.

Partida Rápida, História, Liga, Torneio, Bola 9, Bola 10, Par ou Ímpar, Modo 61, Time Attack, Precisão, Trick Shot, Arcade Combo e Circuito Infinito enviam contextos mensuráveis. Treino livre, abandono e multiplayer não concedem progresso.

Eventos carregam um ID e são deduplicados. Períodos renovam em UTC: dia às 00h, semana na segunda-feira e mês no dia 1. Um relógio local regressivo não reabre um período já observado. O estado guarda as definições escolhidas, portanto uma atualização do catálogo não troca missões no meio do período.

As recompensas usam moedas, XP, pacotes de moedas + XP, títulos, distintivos e cosméticos já existentes. Os valores escalam por frequência e dificuldade. O resgate é transacional: progresso, economia, XP e cosméticos são restaurados se a gravação falhar; o mesmo objetivo não pode ser resgatado duas vezes.

## Interface e Android

A única tela de Missões contém as abas Diário, Semanal, Mensal e Conquistas. Cada cartão mostra objetivo, dificuldade, recompensa, barra de progresso e estado de resgate. Conquistas secretas ocultam requisito e prêmio até o feito acontecer. A lista permanente é paginada em 20 itens e criada em lotes de um cartão por frame.

Botões têm ao menos 56 unidades lógicas de altura, o conteúdo quebra texto em larguras estreitas e a rolagem usa o controlador touch existente. A tela só reconstrói quando os dados mudam ou o jogador troca de aba. O visual reutiliza painéis, tipografia, cores e cenário finais do projeto.

Na medição desktop final, o trecho síncrono da troca de aba levou no máximo 0,72 ms e a memória estática observada foi 87,2 MiB. Esses números verificam o orçamento da implementação no PC; não substituem perfil em hardware Android.

## Validação

| Execução | Cobertura |
| --- | --- |
| `run_mission_tests.gd` | Quantidades, unicidade textual/semântica, famílias, segredos, categorias, recompensas, cosméticos, compatibilidade, 2.025 combinações válidas, rotação, histórico, migração, critérios, deduplicação, rollback, persistência e resets |
| `run_mission_ui_tests.gd` | Abas, quebra responsiva, alvos touch e arrasto em 1280×720, 800×480 e 390×844 |
| `run_progression_tests.gd` | Curva, XP, níveis, recompensas, migração e anti-exploit |
| `run_reference_rules_tests.gd` | Regras e física real, incluindo a chegada de uma tacada física ao snapshot de missões |
| `run_challenge_mode_tests.gd` | Determinismo, 100 mapas, curva, save e lotes de 100/500/1.000 |
| `run_mobile_layout_regression.gd` | Layout 20:9 com cabeçalho, rodapé e mesa ampla |
| `run_ui_flow_tests.gd` | Teclado Android, setas de mira, relógio de tacada, ícones semânticos, menus responsivos e rolagem |
| Cena gráfica `--mission-smoke` | Inicialização completa, resultado de partida, quatro abas e resgate pelo botão |
| Novo processo `--mission-reload-smoke` | Progresso e recompensa persistidos após reinicialização |

Os logs desta validação ficam em `.tooling/mission-tests-current.log`, `.tooling/mission-ui-current.log`, `.tooling/reference-rules-current.log`, `.tooling/run_progression_tests-current.log`, `.tooling/run_challenge_mode_tests-current.log`, `.tooling/run_mobile_layout_regression-current.log`, `.tooling/ui-flow-current.log`, `.tooling/mission-smoke-current.log` e `.tooling/mission-reload-current.log`. A captura gráfica fica em `.tooling/mission-screen.png`.

## Verificações externas pendentes

- Não havia dispositivo em `adb devices`; frame time, spikes, memória, FPS e latência de toque ainda precisam ser medidos em Android de entrada/intermediário.
- A captura automatizada do painel Debugger do editor não estava disponível. A saída e os logs dos processos foram inspecionados diretamente.

O relógio local continua sem proteção contra adulteração deliberada, pois isso exigiria uma fonte de tempo confiável externa. Essa é uma melhoria futura, não um requisito para a persistência local atual.
