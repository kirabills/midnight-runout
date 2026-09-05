# Liga competitiva offline

A Liga usa a implementação competitiva existente (`CareerManager`, `CareerSeasonManager` e `CareerRankingManager`). Não existe um segundo manager, save ou inventário. Toda a temporada funciona localmente contra IA; Online, salas e EOS permanecem separados.

## Fluxo e regras

Cada divisão tem 12 jogadores e 22 rodadas em turno e returno. Uma vitória vale 3 pontos. A ordem da classificação usa pontos, vitórias, saldo de frames, frames vencidos e ID estável como desempate final. Os três primeiros sobem diretamente, posições 4–7 disputam o playoff determinístico e os quatro últimos são rebaixados, exceto na divisão inicial. Na Elite, o primeiro colocado é o campeão máximo.

Os limites ficam centralizados em `CareerConfig`. O resumo competitivo calcula posição, pontos, partidas, vitórias, derrotas, rodadas restantes, distância para o título e promoção, além da margem ou distância de segurança contra o rebaixamento. O contexto da próxima partida é derivado da tabela atual e não altera resultados.

## Adversários e desempenho

Os adversários são locais e persistentes, com nome, nacionalidade, retrato, força, precisão, efeito, defesa, controle de potência, controle emocional e estilo. A dificuldade cresce por divisão e a IA continua usando seus parâmetros reais. Partidas de NPCs são resolvidas por uma simulação estatística determinística e leve quando a rodada avança; nenhuma mesa ou física é instanciada para esses confrontos.

O jogador disputa sua própria partida na mesa principal. A interface pública não permite simular essa partida, preservando a Liga como progressão baseada no desempenho do jogador.

## Temporadas, recompensas e integração

O encerramento registra campeão, promovido, permaneceu ou rebaixado, armazena até 30 temporadas e inicia a divisão seguinte sem apagar ranking ou adversários. Recompensas ficam configuradas por divisão e usam somente a carteira e o inventário cosmético existentes. São moedas e itens visuais; cosméticos repetidos viram um bônus de coleção. IDs por temporada impedem concessão duplicada.

XP permanece independente da classificação: partidas reais concedem XP, e promoção ou título acrescentam os bônus já definidos no sistema de progressão. A faixa competitiva da divisão também aparece nos Torneios como contexto de circuito, sem substituir nem bloquear os modos de torneio existentes.

## Save e compatibilidade

O estado competitivo versão 6 salva temporada, rodada, mundo de adversários, tabela, calendário, resultados, ranking, histórico e recompensas reivindicadas dentro do save global. Estados modernos da versão 5 são normalizados de forma aditiva e preservam a temporada em andamento. A migração do antigo modo de clube continua removendo somente os dados exclusivos daquele modo.

Não há `_process`, busca recorrente na árvore nem trabalho de Liga em segundo plano. Cálculos de contexto acontecem somente ao abrir a interface ou registrar uma rodada.
