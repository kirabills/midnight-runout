# Otimização Android

- Renderizador Mobile, viewport base 1280 × 720 e conteúdo 2D sem luzes dinâmicas.
- Física atualiza apenas durante uma tacada e usa limite de oito substeps.
- IA tem espaço de busca pequeno e determinístico para 16 bolas.
- UI é criada uma vez por tela; modais são liberados ao fechar.
- Desenho usa primitivas, um PNG e a fonte fallback SDF da Godot.
- Áudio procedural reutiliza seis players e quatro streams pré-calculados.

Metas de validação: 60 FPS em intermediários, 30 FPS em entrada, menos de 50 ms no planejamento da IA e ausência de alocações crescentes após 20 partidas. Meça em aparelhos reais com o profiler remoto antes de publicar.

