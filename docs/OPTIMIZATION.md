# Otimização Android e PC

- Física determinística em 120 Hz, com geometria fixa de caçapas/almofadas em cache e estados `MOVING`, `SLOWING` e `SLEEPING`.
- Bolas adormecidas não executam integração, orientação, bolsos ou pares de colisão entre si; um impacto as reativa sem alterar a resposta física.
- A IA usa worker dedicado no desktop e planejamento incremental no Android. O Android usa orçamento `balanced` (80% das candidatas, 75% das simulações e 80% dos passos-base), divide também cada tentativa física em fatias e devolve o controle à renderização dentro de simulações longas.
- A análise de bola na mão também tem orçamento de 2 ms por fatia no Android.
- `Automático`, `Baixo`, `Médio` e `Alto` controlam apenas viewport 3D, malha, sombras e quantidade de efeitos. Física e regras não mudam.
- Áudios da partida são pré-carregados pelo autoload; não há `load()` síncrono na primeira colisão.
- HUD de tempo é limitado a 10 atualizações por segundo e ignora textos que não mudaram.

Benchmark headless reproduzível: `godot --headless --path . --script res://tests/run_performance_profile.gd`.

Perfil de 30/08/2026 na máquina de desenvolvimento: o break de 360 passos ficou em média em 0,372 ms por passo (p95 0,467 ms; pico 3,378 ms). A decisão Hard incremental completa levou em média 1.385 ms distribuídos por cerca de 202 frames; com orçamento Android balanceado, 694 ms por cerca de 101 frames. As maiores fatias medidas foram 2,35 ms e 2,46 ms, respectivamente. O tempo total maior é intencional para eliminar o pico de uma simulação indivisível na thread principal. GPU, temperatura e frame time devem ser confirmados também com profiler remoto em aparelhos-alvo.
