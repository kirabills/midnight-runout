# Otimização Android e PC

- Física determinística em 120 Hz, com geometria fixa de caçapas/almofadas em cache e estados `MOVING`, `SLOWING` e `SLEEPING`.
- Bolas adormecidas não executam integração, orientação, bolsos ou pares de colisão entre si; um impacto as reativa sem alterar a resposta física.
- A IA usa worker dedicado no desktop e planejamento incremental no Android. O Android usa orçamento `balanced` (80% das candidatas, 75% das simulações e 80% dos passos-base), processa uma tentativa física por fatia e devolve o controle à renderização entre tentativas.
- A análise de bola na mão também tem orçamento de 2 ms por fatia no Android.
- `Automático`, `Baixo`, `Médio` e `Alto` controlam apenas viewport 3D, malha, sombras e quantidade de efeitos. Física e regras não mudam.
- Áudios da partida são pré-carregados pelo autoload; não há `load()` síncrono na primeira colisão.
- HUD de tempo é limitado a 10 atualizações por segundo e ignora textos que não mudaram.

Benchmark headless reproduzível: `godot --headless --path . --script res://tests/run_performance_profile.gd`.

Na máquina de desenvolvimento, o break de 360 passos fica em cerca de 0,59 ms por passo (p95 0,77 ms). A decisão Hard incremental completa levou cerca de 465 ms distribuídos por 25 frames; com orçamento Android balanceado, levou cerca de 199 ms distribuídos por 21 frames, com maior fatia de 11,2 ms. Resultados reais de GPU, temperatura e frame time ainda devem ser confirmados com profiler remoto em aparelhos-alvo.
