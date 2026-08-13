# Modo 61

O Modo 61 usa a regra genérica `PointRaceRules`: cada bola legal soma o próprio número e o primeiro jogador que atinge ou ultrapassa a meta vence. Bolas de uma mesma tacada são deduplicadas e somadas somente depois que a física termina.

## Configuração

Os parâmetros editáveis ficam no grupo **Modo 61** de `PoolSimulation`:

- `mode_61_winning_score`: meta da corrida, padrão `61`;
- `mode_61_continue_turn_after_pot`: mantém o turno após uma encaçapada legal;
- `mode_61_foul_point_penalty`: desconto por falta, padrão `0`;
- `mode_61_show_remaining_points`: habilita alertas quando faltam poucos pontos.

Esses valores são copiados para `PointRaceRules` ao iniciar ou reiniciar uma partida. Para criar uma variante 31 ou 101, altere a meta sem modificar a física, o HUD ou a avaliação principal da regra.

## Fluxo

1. A física registra as bolas encaçapadas uma única vez durante a tacada.
2. Quando todas as bolas param, `PointRaceRules.evaluate_shot()` valida contato, falta e continuidade.
3. Em uma tacada sem falta, as bolas numéricas geram pontos para quem jogou.
4. Se a branca cair junto com bolas numéricas, a soma dessas bolas vai para o adversário. Nenhuma bola adicional é retirada.
5. Se somente a branca cair, a maior bola numérica ainda ativa sai da mesa e seu valor vai para o adversário.
6. Uma transferência por scratch também pode atingir a meta e encerrar a partida imediatamente.
7. Se a branca não tocar nenhuma bola na primeira tacada, a vez passa, a branca volta ao ponto inicial e o adversário recebe mão livre restrita à área inicial; a tacada é contabilizada e a próxima não é outra saída.
8. O HUD recebe um único evento agregado com bolas, ganho da tacada, jogador beneficiado, placares e marco.
9. Ao alcançar a meta, novas tacadas são bloqueadas e a tela de resultado mostra placar, bolas, maior sequência e duração.

## IA

`AI61Strategy` complementa o planejador modular existente. A avaliação usa probabilidade, valor da bola, posição seguinte, risco, pontos restantes e diferença de placar. Bolas capazes de encerrar a partida recebem bônus proporcional à chance real; uma bola impossível não vence apenas pelo valor. O risco de scratch inclui o valor que seria transferido ao oponente e uma penalização extra quando essa transferência puder encerrar a partida. Quando está atrás, a IA aceita mais ofensiva de valor. Quando está à frente, penaliza risco e valoriza jogadas de segurança.

As dificuldades continuam definindo orçamento, profundidade e variedade de planejamento. A estratégia por valor cresce com a capacidade de raciocínio do perfil sem substituir o erro humano de execução por mira perfeita.
