# Circuito Infinito — Circuito de Maestria

## Experiência

O Circuito Infinito é uma jornada procedural de provas individuais de sinuca. Cada setor possui uma habilidade principal, duas habilidades de apoio, uma regra própria e sete etapas com as funções de introduzir, praticar, variar, combinar, decidir, preparar e examinar.

O jogador começa cada camada escolhendo uma rota:

- **Controle:** margem maior e recompensa base.
- **Técnica:** execução mais exigente e recompensa 20% maior.
- **Pressão:** tempo ou sequência mais rigorosos, recompensa 35% maior e mira preservada.

A run possui três pontos de fôlego. Uma falha consome um ponto e permite repetir a mesma seed, treinar ou escolher outra rota. Um nó de recuperação pode restaurar um ponto em troca da oportunidade de uma prova com maior pontuação. A run termina somente quando o fôlego chega a zero.

## Famílias e conteúdo

A primeira biblioteca possui seis famílias e trinta gramáticas curadas:

- Corte Cirúrgico;
- Zona da Branca;
- Ritmo de Mesa;
- Rota Numerada;
- Entre Tabelas;
- Efeito Preciso.

Cada família tem cinco gramáticas próprias. Uma gramática descreve relações de mesa, posições de alvos, obstáculos estáticos e, quando necessário, zonas da branca. Os obstáculos usam colisão circular própria, nunca entram na lista de bolas e nunca se movem ou caem em caçapas. Variações pequenas de coordenadas ou números não são consideradas conteúdo novo.

O planejador de setor escolhe as famílias e os papéis de cada etapa antes da geração dos nós. O chefe usa a família principal e somente condições já apresentadas no setor.

## Dificuldade

A dificuldade é calculada em quatro eixos de 1 a 5:

- execução;
- planejamento;
- pressão;
- restrições.

Os setores seguem ciclos de introdução, desenvolvimento, combinação e exame. Depois de atingir os limites seguros de precisão, a curva passa a variar composição e decisões. Quantidade de bolas, modificadores e rating permanecem limitados.

## Regras de setor

- **Linha de Ouro:** preserva bônus ao concluir sem falta.
- **Mesa Impecável:** aumenta o bônus por sequência limpa.
- **Saída Valiosa:** oferece uma zona opcional de posicionamento.
- **Pulso do Relógio:** encaçapadas recuperam tempo em provas cronometradas.

As regras não alteram física, touch ou precisão da mira.

## Pontuação e feedback

Uma estrela exige conclusão. A segunda e a terceira usam métricas próprias da família: par de tacadas, distância ao centro da zona, tempo preservado, sequência, tabela válida ou execução sem falta.

O resultado explica a medida obtida. O modal anterior à prova mostra ação, condição de falha, quatro eixos de dificuldade, regra do setor, critérios das três estrelas, fôlego e recompensa.

Moedas e XP usam um crescimento limitado por setor. Rotas, elite e chefe aplicam multiplicadores conhecidos. Treino não concede recompensa, e a repetição continua protegida pelos IDs idempotentes existentes.

## Arquitetura

- `ChallengeFamilyCatalog`: seis famílias e trinta gramáticas.
- `ChallengeSectorPlanner`: tema, regra, ciclo, papéis e rotas.
- `ChallengeNovelty`: impressão e chave semântica.
- `ChallengeMetrics`: avaliação específica e condição de posição.
- `ChallengeDifficulty`: quatro eixos e limites.
- `ProceduralChallengeGenerator`: geração determinística por plano de nó.
- `ChallengeValidator`: estrutura, geometria, zonas e compatibilidade.
- `ChallengeMapGenerator`: 16 nós, três entradas, recuperação e chefe.
- `ChallengeModeManager`: run, fôlego, checkpoint, telemetria local e recompensas.
- `ChallengeMapView`: mapa responsivo, touch, rota e estado dos nós.

`PoolSimulation` continua sendo a única física. O modo adiciona contadores por evento, distância final da branca, desenho simples das zonas e bumpers estáticos com resposta física própria.

## Android

- O setor mantém exatamente 16 nós.
- O mapa atualiza a pulsação visual a 20 Hz.
- A geração não ocorre em `_process()`.
- Zonas são desenhadas no mesmo canvas, sem Nodes extras.
- HUD só emite alterações quando o resumo muda.
- Save, recordes, assinaturas e telemetria usam estruturas limitadas.
- Touch, mira, força e precisão física não variam com a qualidade gráfica.

## Testes

- `run_challenge_mode_tests.gd`: catálogo, gramáticas, determinismo, 100 mapas, alcance, quatro eixos, métricas, fôlego, recuperação, migração e lotes de 100/500/1.000.
- `run_challenge_ui_flow_tests.gd`: mapa, três rotas, contrato, mesa física, consumo de fôlego e repetição.
- `run_reference_ui_tests.gd`: treino físico, dica, demonstração, carteira e preservação da run.
- `run_reference_rules_tests.gd`: eventos e regras na simulação física.

O documento [PLANO_CIRCUITO_INFINITO.md](PLANO_CIRCUITO_INFINITO.md) mantém a auditoria de design, as referências externas e os critérios de aceite.
