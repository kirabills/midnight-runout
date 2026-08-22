# Auditoria de referências mobile de sinuca

Data: 2026-08-02. Esta é uma auditoria representativa dos jogos que definem os principais subgêneros mobile; não é tecnicamente possível enumerar todos os clones e títulos já publicados. Foram analisadas fontes oficiais, páginas de loja e documentação histórica, sem copiar assets, nomes, interface ou código.

## Referência histórica: Midnight Pool

A referência foi usada para princípios, não para copiar conteúdo: personagens com estilos claros, conversa pré-partida junto à mesa, campanha que transforma uma sequência de partidas em progressão narrativa, visão superior legível, assistência sem eliminar o desafio e física com sensação de peso. Midnight Runout aplica isso com personagens, arte, história e interface próprias, usando falas sequenciais curtas e retorno rápido ao jogo.

Fontes consultadas: [Pocket Gamer — Midnight Pool 3](https://www.pocketgamer.com/midnight-pool-3/review/), [Nintendo Life — Midnight Pool](https://www.nintendolife.com/reviews/2008/08/midnight_pool), [MobyGames — screenshots e fluxo](https://www.mobygames.com/game/98126/midnight-pool-3/screenshots/).

## Referências e padrões observados

- **8 Ball Pool (Miniclip):** coleção e atributos de tacos, moedas, locais progressivos, ajuste de sensibilidade, barra reposicionável e spin acessado tocando na bola branca. A própria documentação descreve arrastar a branca para bola na mão. Fontes: https://support.miniclip.com/hc/en-us/articles/360020665798--How-to-start-playing-8-Ball-Pool e https://support.miniclip.com/hc/en-us/articles/203747476-How-to-Move-the-Cue-Ball-8-Ball-Pool
- **Virtual Pool Mobile:** referência mais direta para gesto físico: girar o taco movendo o dedo, tocar no taco, puxar para trás e lançar para frente; carreira por seis salas, chefes e dinheiro. Fonte: https://www.celeris.com/virtual_pool_mobile_overview.html
- **Pooking — Billiards City:** campanha single-player por bares/cidades, controles suaves e controle touch do taco. Fonte: https://apps.apple.com/us/app/pooking-billiards-city/id1299421779
- **Pro Pool 2026:** entrada simples para casual, controle completo da bola branca para avançado, múltiplas câmeras e diferentes mesas. Fonte: https://apps.apple.com/br/app/pro-pool-2022/id556429076
- **Snooker Stars:** controle touch que tenta desaparecer da frente do jogador, carreira de desafios e forte ênfase na sensação física. Fonte: https://apps.apple.com/gb/app/snooker-stars/id1137235888
- **Real Pool 3D:** CPU offline, dificuldades, modos 8/9/UK/snooker, seis tacos e controle de English. Fonte: https://apps.apple.com/gb/app/real-pool-3d/id1156081906
- **Pool Ninja:** carreira offline, oito mesas com dificuldade/aposta/recompensa crescente e mais de quarenta tacos. Fonte: https://apps.apple.com/us/app/pool-ninja-8-ball-billiards/id1059407898
- **Midnight Pool 3:** carreira contra personagens por dinheiro, loja de taco/equipamentos, progressão de XP, mira girando o taco, força, spin e vários modos. Fonte histórica: https://www.mobygames.com/game/98126/midnight-pool-3/

## Decisões adotadas em Midnight Runout

1. A mesa ocupa a maior área útil; HUD não cobre a trajetória.
2. O dedo gira a mira na mesa. A tacada não usa botão: o jogador toca no próprio taco, puxa para trás e solta.
3. Tocar na bola branca abre um seletor espacial de ponto de contato, não dois sliders abstratos.
4. Modo História é uma sequência de seis distritos; cada um exige vencer dez NPCs e alterna Bola 8, Bola 9 e Modo 61.
5. Moedas são ganhas offline em partidas; tacos são comprados diretamente, sem loot boxes.
6. Tacos exibem força, mira, efeito e controle, e alteram potência/spin de forma limitada.
7. Cada região muda tecido, madeira, detalhe metálico, adversário e dificuldade da IA.
8. Partida rápida, Modo História e prática são fluxos realmente executáveis; telas não anunciam modos inexistentes como prontos.
