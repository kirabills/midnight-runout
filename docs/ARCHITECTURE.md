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
- `ui/app.gd`: composição responsiva das telas e tradução; não decide regras.

Signals conectam a simulação ao HUD. Recursos de domínio não dependem da UI. Novas regras devem expor `legal_targets()` e `evaluate_shot()`; novos modos devem configurar uma partida sem duplicar a simulação.
