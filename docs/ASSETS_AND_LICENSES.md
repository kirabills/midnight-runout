# Assets e licenças

Os assets raster do projeto — ícone, salão noturno, folhas de retratos NPC e atlas premium de 35 tacos — foram criados especificamente para Midnight Runout por geração de imagem OpenAI. O emblema Midnight Runout foi redesenhado em 9 de agosto de 2026; os demais assets foram gerados em 2 de agosto de 2026. As duas folhas de personagens contêm 30 rivais originais. Não exigem atribuição e não derivam de conteúdo de outro jogo ou de pessoas reais.

A mesa, tacos, bolas, painéis, marcações e efeitos são desenhados em runtime com primitivas da Godot. Interface e falta usam PCM original; tacada, colisões, borracha e caçapa usam gravações reais listadas abaixo. A antiga rolagem sintetizada foi removida para não mascarar o impacto real.

## Ícones de interface

Os ícones vetoriais em `assets/ui/icons/` pertencem ao projeto [Lucide](https://lucide.dev/) e usam a licença ISC. Os traços foram fixados em branco para receber a modulação de cor da interface da Godot. A cópia integral da licença está em `assets/ui/icons/LUCIDE_LICENSE.txt`.

## Áudio de sinuca

- `ball_collision_real.mp3`: “billiard ball clack”, Za-Games, Freesound 539854, CC0 1.0.
- `cue_strike_zoom_h5.mp3`: “SPRTIndor_Billiard Cue Ball Strike 01_KVV AUDIO_FREE”, KVV Audio, Freesound 830221, CC BY 4.0. Gravação ativa captada em Zoom H5 com microfone XYH-5, reproduzida sem síntese ou alteração de pitch.
- `cue_strike_real.mp3`: “pool-ball-strike.wav”, mccarthy@bedmas.com, Freesound 42365, CC0 1.0. Alternativa antiga, não usada durante a partida.
- `cushion_real.mp3`: “pool-ball-bounce-off-rail.wav”, mccarthy@bedmas.com, Freesound 42364, CC0 1.0.
- `pocket_real.mp3`: “Pool Ball in pocket.wav”, jtroan, Freesound 241373, CC BY 3.0. Conversão para MP3 fornecida pelo preview oficial do Freesound.
- `cue_strike_cc0_routenote.mp3`: “Pool Cue Strike”, Synchedin SFX/RouteNote Licensing, CC0. Alternativa arquivada, não usada durante a partida.
- `ball_pocket_cc0_routenote.mp3`: “Pool Ball Rolling in Pool Table”, Synchedin SFX/RouteNote Licensing, CC0. Gravação ativa da bola encaçapada e percorrendo o retorno.

Os arquivos estão em `assets/audio/`. Atribuições a KVV Audio e jtroan devem permanecer nos créditos distribuídos com o jogo.

## Música de fundo

- `jazzy_blues_lushogames_cc0.mp3`: “Jazzy blues”, LushoGames, [OpenGameArt](https://opengameart.org/content/jazzy-blues), CC0.
- `jazz_pop_prosensory_cc0.mp3`: “Jazz / Pop”, Alex McCulloch / Pro Sensory, [OpenGameArt](https://opengameart.org/content/jazz-pop), CC0.
- `empty_stretch_zane_little_cc0.mp3`: “Empty Stretch”, Zane Little Music, [OpenGameArt](https://opengameart.org/content/empty-stretch), CC0.
- `bossa_nova_joth_cc0.mp3`: “Bossa Nova”, Joth, [OpenGameArt](https://opengameart.org/content/bossa-nova), CC0.
- `catchy_swing_doge_cc0.mp3`: “Catchy Swing”, Doge, [OpenGameArt](https://opengameart.org/content/catchy-swing), CC0.
- `chromatic_jazz_prosensory_cc0.mp3`: “Electronic Jazz (Chromatic)”, Alex McCulloch / Pro Sensory, [OpenGameArt](https://opengameart.org/content/electronic-jazz-chromatic), CC0.
- `wild_jazz_prosensory_cc0.mp3`: “Wild Jazz”, Alex McCulloch / Pro Sensory, [OpenGameArt](https://opengameart.org/content/wild-jazz), CC0.
- `jazz_snippet_prosensory_cc0.mp3`: “Jazz Snippet”, Alex McCulloch / Pro Sensory, [OpenGameArt](https://opengameart.org/content/jazz-snippet), CC0.
- `moil_ruskerdax_cc0.mp3`: “Moil”, Ruskerdax, [OpenGameArt](https://opengameart.org/content/moil), CC0.
- `the_chime_prosensory_cc0.mp3`: “The Chime”, Alex McCulloch / Pro Sensory, [OpenGameArt](https://opengameart.org/content/the-chime), CC0.

As dez faixas instrumentais formam uma playlist aleatória contínua. Cada ciclo toca todas uma vez, sem repetir imediatamente a última faixa; somente a próxima música é carregada em segundo plano para limitar uso de memória e spikes no Android. O volume continua independente e configurável.

O registro detalhado está em `assets/licenses/ASSET_LICENSES.md`.
