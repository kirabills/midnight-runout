# Arquitetura da IA

## Fluxo de uma decisão

1. `AITableAnalyzer` cria um snapshot somente quando chega a vez da IA. Ele mede bolas ativas, aglomerações, complexidade e alvos legais.
2. `AITargetSelector` e `AIPocketSelector` reduzem o espaço de busca.
3. `AITrajectoryPredictor` gera ghost ball e corredores com diâmetro real, além de candidatas diretas, tabelas, saídas e combinações.
4. `AISafetyPlanner` produz contatos legais defensivos quando o perfil permite.
5. `AIPowerCalculator` usa distância, corte, tipo de tacada e desaceleração do pano. `AISpinCalculator` usa efeito moderado para posição.
6. `AIShotPlanner` pontua ataque, próxima posição, defesa, falta, scratch, borda e complexidade.
7. `AIPhysicsSimulator` integra somente as melhores candidatas em passos fixos e com a geometria autoritativa de tabelas, bicos e caçapas, verificando primeiro contato, colisões, caçapa planejada e posição final da branca.
8. `PoolAIController` escolhe a finalista, preserva a direção e o efeito lateral validados, aplica somente as variações de execução permitidas pelo perfil sem reduzir a força abaixo do piso físico e entrega a tacada ao simulador principal.

`PoolAI` permanece como uma fachada de compatibilidade; cenas existentes não precisam conhecer os módulos internos.

## Famílias de jogada

- `direct`: ghost ball tradicional e dois corredores livres;
- `bank`: uma tabela da bola-alvo, calculada pela caçapa refletida;
- `kick`: uma tabela da branca para obter contato legal;
- `combination`: primeiro contato sempre na bola legal, com segunda bola direcionada à caçapa;
- `safety`: contato legal de baixa força visando distância e trilho;
- `fallback`: último recurso conservador quando nenhuma rota completa é encontrada.

As combinações de 8 bolas nunca planejam encaçapar o grupo adversário ou a 8 antecipadamente. Na bola 9, a primeira bola tocada continua sendo a menor, mas uma combinação legal para a 9 pode ser avaliada.

## Estados e ciclo de vida

O jogador vê as fases de análise, escolha e preparação. Um token por turno invalida corrotinas antigas em reinício ou troca de estado; a IA nunca dá a tacada de uma análise cancelada. A mesa não é analisada a cada frame.

Quando recebe bola na mão, o controlador amostra posições legais, rejeita sobreposições e escolhe uma colocação equilibrando qualidade da próxima tacada, distância de caçapas e controle central.

## Depuração e métricas

`AIDebugVisualizer` desenha direção, ghost ball, corredor, caçapa e ponto de tabela apenas em builds de depuração. `AIMetrics` registra localmente quantidade de decisões, tempo, candidatas, simulações, tipos, faltas e scratches e pode emitir CSV. Nenhum dado é enviado pela rede.

## Limites conhecidos

O simulador interno compartilha com a partida as constantes relevantes para a decisão: atrito, restituição, efeito, transição de rolamento, amortecimento, funil de caçapa e os 18 segmentos de borda e bicos. A partida continua sendo a autoridade final. Não são modelados deformação da mesa, masse ou squirt detalhado, e a busca estratégica é de profundidade limitada, não uma árvore Monte Carlo completa.
