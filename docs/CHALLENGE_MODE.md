# Modo Desafio — Infinito Procedural

## Auditoria da base existente

O modo foi integrado sem duplicar sistemas maduros do projeto:

- `PoolSimulation` continua sendo a única mesa e a única simulação física. O desafio fornece apenas layout, objetivo e limites.
- `SaveService` continua responsável pela escrita segura em arquivo temporário e backup.
- `ProgressionManager`, `CosmeticManager` e a carteira existente recebem XP, cosméticos e moedas com IDs idempotentes.
- `app.gd` preserva a navegação e os componentes visuais existentes. O mapa é um `Control` isolado porque precisa de desenho e touch próprios.

O ponto de maior risco era misturar o ciclo de turnos contra IA com uma prova individual. O modo `challenge` ganhou uma resolução de tacada própria, mas reutiliza colisões, caçapas, tabelas, efeito, mira, controles e renderização da mesa.

## Arquitetura

- `ChallengeContent`: catálogo de tipos, templates, modificadores e temas.
- `ChallengeDifficulty`: curva por profundidade, setor e categoria do nó.
- `ProceduralChallengeGenerator`: geração determinística, tentativas limitadas, anti-repetição e fallback seguro.
- `ChallengeValidator`: limites da mesa, sobreposição, alvos, rotas básicas e combinações impossíveis.
- `ChallengeMapGenerator`: setor com sete camadas, ramificações, elite, prêmio e chefe.
- `ChallengeScore`: estrelas, eficiência e pontuação.
- `ChallengeSaveData`: schema, migração e limites de memória/save.
- `ChallengeModeManager`: run, checkpoint, meta-progressão, recompensas e depuração.
- `ChallengeMapView`: mapa responsivo com orientação horizontal ou vertical, pan, zoom e hit areas touch.

Somente o setor atual (no máximo 16 nós) fica no save e na interface. Ao derrotar o chefe, o setor seguinte substitui o anterior. A progressão pode continuar indefinidamente sem crescimento ilimitado de Nodes, draw calls ou tamanho do save. Históricos também são limitados.

## Geração e justiça

Cada desafio contém seed, tipo, template, dificuldade, modificadores, recompensa e layout JSON-safe. A mesma seed reproduz o mesmo conteúdo. Os alvos usam números variados e os layouts incluem bolas bloqueadoras físicas; em provas de precisão e puzzle, encaçapar um bloqueador protegido encerra a tentativa. O gerador tenta novas derivações quando a assinatura apareceu recentemente ou quando o validador rejeita o layout; após um número fixo de tentativas usa uma prova segura com dois alvos e um bloqueador.

A dificuldade altera progressivamente a quantidade de bolas, margem de tacadas, tempo e até dois modificadores. Elite e chefe aumentam risco e recompensa, mas os limites permanecem jogáveis. Uma escolha fecha os outros nós daquela camada, evitando farming da mesma bifurcação.

Estrelas consideram conclusão, par de tacadas, tempo e faltas. Pontuação considera dificuldade, risco e eficiência; repetir tacadas não gera pontos. Derrota ou abandono encerra a run. Moedas e XP já obtidos permanecem.

## Android e desempenho

- Nenhuma geração ocorre em `_process()`; ela acontece ao criar uma run ou atravessar um setor.
- O mapa redesenha a animação de disponibilidade a 20 Hz e mantém quantidade fixa de elementos.
- Em retrato, o mapa gira a direção de progressão para preencher a tela vertical.
- Nós têm área de toque de 68 px, além dos controles de zoom e pan.
- A simulação física continua no kernel fixo já otimizado do projeto; o modo adiciona apenas contadores simples por evento/tacada.
- Save, assinaturas recentes e recordes são limitados.

## Debug e validação

Em builds de debug, o mapa oferece:

- seed, setor e estado do validador;
- regeração controlada do setor;
- lotes de 100, 500 e 1.000 desafios.

`tests/run_challenge_mode_tests.gd` cobre determinismo, serialização JSON, anti-repetição, 100 mapas completos, alcançabilidade, curva, estrelas, limites do save e os três lotes. O smoke de integração percorre mapa, seleção, mesa física, conclusão, moedas, XP e save; outro processo confirma o reload.

## Extensões preparadas

- `ProceduralChallengeGenerator.daily_seed()` fornece a seed estável para um desafio diário.
- Novos tipos e modificadores entram pelo catálogo, preservando o pipeline de validação.
- O checkpoint de setor permite recomeçar sem apagar meta-progressão.
- Recordes persistidos já guardam seed, tipo, estrelas, pontuação e horário para futuros rankings ou fantasmas.
