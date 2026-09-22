# Arquitetura

O projeto separa simulação, regras, decisão da IA, persistência e apresentação.

- `gameplay/physics/pool_simulation.gd`: estado das bolas, integração em passo fixo, colisões, entrada touch e desenho da mesa.
- `gameplay/rules/eight_ball_rules.gd`: decisões puras de turno, grupo, falta e vitória.
- `ai/pool_ai.gd`: avaliação limitada de alvo/caçapa e aplicação de erro por dificuldade.
- `core/physics_profile.gd`: parâmetros reutilizáveis dos perfis Arcade, Equilibrado e Realista.
- `autoload/save_service.gd`: dados locais, migração, escrita temporária e backup.
- `autoload/audio_service.gd`: mixer híbrido de gravações licenciadas e transientes PCM procedurais.
- `autoload/eos_manager.gd`: inicialização modular do SDK EOS e autenticação Connect por Device ID.
- `autoload/eos_lobby_manager.gd`: descoberta, matchmaking, lobby, transporte P2P e janela de reconexão.
- `autoload/online_multiplayer_service.gd`: máquina de estado da partida, validação, sequência, ACK e autoridade de rede.
- `network/pool_state_codec.gd`: protocolo binário menor que o limite de 1.170 bytes por pacote do EOS P2P.
- `data/game_content.gd`: seis regiões, 60 NPCs e 65 tacos, com diálogos, economia e atributos fora da UI.
- `ui/spin_pad.gd`: ponto de contato touch da bola branca.
- `ui/app.gd`: fachada da cena principal e compatibilidade das rotas públicas;
  não decide regras.
- `ui/app/app_bootstrap.gd`: orientação, idioma, conexões de autoload e
  configuração inicial da cena raiz.
- `ui/app/app_launch_runner.gd`: roteamento isolado de smokes, cenários de
  inspeção e capturas visuais; o bootstrap normal não conhece argumentos de
  automação nem mantém fixtures de teste.
- `ui/app/commerce_flow.gd`: fluxo de loja, roleta, inventário e configurações.
- `ui/app/app_navigator.gd`: composição da camada visual, safe area, transições,
  restauração de scroll, ciclo responsivo dos modais e navegação de retorno.
- `ui/app/app_ui_support.gd`: fábrica compartilhada dos controles, previews,
  seletores touch e contrato explícito do teclado virtual Android.
- `ui/app/progression_ui.gd`: cartões, barras e animações de XP, sem misturar
  a apresentação da progressão com a resolução das recompensas.
- `ui/app/app_shell.gd`: telas e modais globais — splash, menu, seleção de jogo,
  hubs, perfil, missões, notificações e partida rápida — sem estado de domínio próprio.
- `ui/app/match_coordinator.gd`: criação e conexão da partida com os sinais da
  fachada, sem alterar a simulação, a IA, a física ou os protocolos online.
- `ui/app/match_result_flow.gd`: resolução de recompensas, XP e apresentação
  do resultado; encaminha finais de desafio, carreira e torneio aos seus fluxos.
- `ui/app/match_hud.gd`: montagem e atualização completa do HUD e dos controles
  touch da partida, incluindo relógio, mira contínua, avisos, power-ups,
  resultados e recursos gráficos compartilhados.
- `ui/app/online_flow.gd`: entrada em salas, matchmaking e eventos de rede da
  UI; mantém autoridade, transporte EOS e validação física existentes.
- `ui/app/{campaign,career,tournament,challenge}_flow.gd`: coordenadores dos
  ciclos de entrada e continuidade de cada modo e donos de suas telas;
  `app.gd` preserva apenas as rotas públicas como fachada.
- `ui/screens/{profile_editor,modes}_screen.tscn`: editor de perfil e catálogo
  de modos extraídos como cenas reutilizáveis, mantendo teclado Android, touch
  e dados reais do jogo.
- `ui/**/*.tscn`: fronteiras reutilizáveis das telas já extraídas; a cena raiz
  as instancia sem mudar os dados, previews ou renderizadores usados em jogo.

Signals conectam a simulação ao HUD. Recursos de domínio não dependem da UI. Novas regras devem expor `legal_targets()` e `evaluate_shot()`; novos modos devem configurar uma partida sem duplicar a simulação.
