# Auditoria de regras

Revisão feita em 2 de agosto de 2026 contra o livro **WPA Rules of Play**, vigente desde 15 de setembro de 2025:
https://wpapool.com/wp-content/uploads/2025/09/2025.09.15-WPA-Rules.pdf

## Bola 8

- Rack triangular com a bola 8 no centro e uma lisa/uma listrada nos cantos inferiores.
- A saída não define grupos; a mesa continua aberta mesmo quando uma bola cai.
- Sem bola encaçapada, quatro bolas objeto precisam chegar à tabela para a saída ser legal.
- Bola 8 encaçapada em saída legal é recolocada, sem encerrar a partida.
- Depois de atribuído o grupo, a primeira bola atingida deve pertencer ao jogador.
- Depois do contato, alguma bola deve cair ou qualquer bola deve chegar à tabela.
- Faltas passam a vez e concedem bola na mão ao adversário.
- Encaçapar a 8 antes de limpar o grupo, ou junto com falta, perde a partida.

O jogo usa chamada assistida/implícita para tacadas evidentes em vez de exigir confirmação manual de bola e caçapa a cada jogada, preservando o fluxo em telas touch.

Como regra compartilhada desta versão, se a branca não tocar nenhuma bola na primeira tacada, a vez passa, a branca retorna ao ponto inicial e o adversário recebe posicionamento livre atrás da linha de cabeça. Essa tentativa conta como a primeira tacada; portanto, a seguinte não repete a lógica de saída.

## Bola 9

- Rack em losango, bola 1 no ápice e bola 9 no centro.
- A branca deve tocar primeiro a bola de menor número ainda na mesa.
- Uma combinação legal que encaçape a 9 vence imediatamente; não é necessário limpar as bolas anteriores.
- Bola 9 encaçapada em falta é recolocada.
- Tacada legal com qualquer bola encaçapada mantém o jogador na mesa.
- Falta passa a vez com bola na mão.
- Três faltas consecutivas do mesmo jogador perdem a partida.
- O antigo limite artificial de 15 tacadas foi removido.

O *push out* opcional da segunda tacada não é oferecido nesta variante mobile; todas as demais tacadas seguem a ordem e as penalidades acima.

## Modos autorais

Time Attack, Precisão, Trick Shot e Arcade Combo não são disciplinas WPA. Seus textos agora descrevem exatamente a lógica aplicada: todos são duelos contra NPC, bolas encaçapadas em falta não pontuam, e o vencedor é decidido pela meta ou pela comparação final de pontos.
