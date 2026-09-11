# Auditoria e plano — Circuito Infinito

## Decisão de produto

O Circuito Infinito deve se tornar uma jornada de maestria de sinuca, com setores curtos, escolhas de rota compreensíveis e desafios que testam habilidades diferentes. A geração procedural continuará sendo usada, mas passará a montar provas a partir de regras e layouts desenhados para ensinar, combinar e testar técnicas reais.

O plano escolhido não cria outra física, outra economia, inventário, cartas, Battle Pass, leaderboard ou backend. Ele evolui o modo e reutiliza `PoolSimulation`, save, moedas, XP, cosméticos, mapa e controles atuais.

## Diagnóstico da versão atual

### O que já funciona bem

- A mesma seed reproduz mapa e desafio.
- O mapa mantém no máximo 16 nós e o save limita históricos, o que é adequado para Android.
- A geração ocorre fora de `_process()` e possui validação, tentativas limitadas e fallback seguro.
- O modo reutiliza a física, a mira, o touch, os cosméticos, a progressão e a economia existentes.
- O jogador vê objetivo, limites, modificadores, recompensa e pode treinar a mesa.
- A rota escolhida fecha as alternativas da mesma camada, impedindo coleta repetida de recompensas.

### Por que a experiência perde força

| Problema | Evidência atual | Efeito no jogador |
|---|---|---|
| Variedade principalmente combinatória | 13 tipos são formados com apenas 8 templates, até 3 bloqueadores e até 2 modificadores | Mesas parecem diferentes, mas muitas pedem essencialmente “encaçape os alvos” |
| Tipos sobrepostos | Precisão, Limpa-mesa, Alto risco, Chefe e parte de Efeito usam a mesma conclusão básica | O nome muda mais que a decisão durante a tacada |
| Dificuldade numérica e linear | A profundidade aumenta bolas, bloqueadores, limites e `rating`; bolas e modificadores atingem o teto, mas o `rating` continua crescendo | A novidade estabiliza enquanto pontos e recompensas continuam escalando |
| Chefes sem identidade | `boss` sorteia template e recebe mais bolas, três bloqueadores e dois modificadores | O final do setor não examina o que o setor ensinou |
| Caminhos com pouca estratégia | Os nós mostram prova e recompensa, mas a run não possui estado que diferencie uma rota segura de uma rota arriscada | A escolha tende a ser “qual desafio parece mais fácil” |
| Estrutura igual em todos os setores | Todas as rotas repetem sete camadas, elite, prêmio e chefe | O tema muda de nome e cor, não de comportamento |
| Pontuação genérica | Todas as provas usam tacadas, tempo e faltas para as três estrelas | Controle da branca, tabela, efeito e ordem não recebem avaliação própria |
| Derrota abrupta | Uma única falha chama `_end_run()` | O jogador perde a continuidade antes de aprender com a tentativa |
| Ajuda tardia e separada | A demonstração aparece somente após cinco falhas no treino | O feedback sobre o erro chega tarde e fora do fluxo principal |
| Anti-repetição estreita | A assinatura considera tipo, template, contagens e modificadores | Não distingue geometria, caçapa, ritmo, condição de falha ou habilidade dominante |
| Economia sem teto | Moedas e XP crescem com o número do setor | Uma run muito longa pode distorcer a recompensa por minuto |

## Auditoria de referências externas

As referências foram usadas para identificar princípios. O plano abaixo cria conteúdo e identidade próprios.

### Modos de sinuca

- O manual oficial de **Pure Pool** separa provas por regras que mudam o estado da partida: tempo com penalidade por falta, tempo recuperado ao encaçapar, sequência que termina ao errar e bolas adicionais em intervalos. A lição é que cada família precisa de um ritmo, uma pressão e uma condição de domínio próprios, e não apenas outro layout. Fonte: [manual oficial de Pure Pool](https://dlassets-ssl.xboxlive.com/public/content/57dccc46-232a-44d2-b5de-c978cdb6dffa/GameManual/d5e18c8b-5854-45cc-b5d7-4c9ff66105cf/en-SG/index.html).
- **Pocket Run Pool** mostra como uma única regra legível — o valor das caçapas muda depois das tacadas — transforma a escolha de alvo e cria risco contra pontuação. Também admite alguns erros antes do fim. A lição é dar consequência tática entre tacadas e margem para recuperação. Fonte: [editorial da App Store sobre Pocket Run Pool](https://apps.apple.com/us/story/id1435236417).
- A documentação oficial de **8 Ball Pool** apresenta regras e prêmios antes da entrada, oferece treino separado e usa eventos com condições distintas. A lição aplicável é permitir que o jogador entenda o contrato completo antes de comprometer a run. Fonte: [guia oficial do 8 Ball Pool](https://support.miniclip.com/hc/en-us/articles/360020665798--How-to-start-playing-8-Ball-Pool).

### Maestria e geração procedural

- A **Billiard University** organiza treino em habilidades reconhecíveis: cortes, stop, follow, draw, stun, controle da branca, posição, sequências, defesa, kicks, banks e abertura. Os exercícios usam tentativas e pontuação progressiva. Essa taxonomia é uma base mais rica que aumentar apenas bolas e bloqueadores. Fonte: [catálogo de exercícios da Billiard University](https://bu-rn.com/drills).
- Uma apresentação da GDC sobre roguelikes associa a longevidade à busca de maestria. Para este jogo, a run deve revelar evolução técnica e decisões melhores, não depender somente de conteúdo aleatório. Fonte: [GDC Vault — The Untapped Potential of Roguelikes](https://www.gdcvault.com/play/1022119/AI-in-Game-Design).
- A apresentação **Handmade Detail in a Procedural World** alerta para conteúdo procedural arbitrário e defende combinar detalhe criado à mão com geração. A aplicação direta é usar gramáticas de layout curadas, com variações controladas e solução pretendida registrada. Fonte: [GDC Vault — Handmade Detail in a Procedural World](https://gdcvault.com/play/1022837/Handmade-Detail-in-a-Procedural).
- **Slay the Spire** explicita rotas seguras e arriscadas, encontros e chefes diferentes. O princípio útil é a escolha antecipada com consequência conhecida. O Circuito não precisa copiar cartas, relíquias ou inventário. Fonte: [página oficial de Slay the Spire na Steam](https://store.steampowered.com/app/646570/slay_the_spire/).

## Alternativas avaliadas

| Alternativa | Conteúdo | Custo | Resultado provável |
|---|---|---:|---|
| A — Ajuste conservador | Mais templates, textos melhores e pesos de sorteio | Baixo | Reduz repetição imediata, mas preserva os problemas de rota, domínio e chefes |
| **B — Circuito de Maestria** | Famílias técnicas, setores com identidade, rotas com risco claro, tolerância a falhas e pontuação específica | **Médio** | **Melhor relação entre variedade real, clareza, manutenção e desempenho** |
| C — Roguelite completo | Vantagens acumuláveis, inventário, sinergias, eventos e grande metaprogressão | Alto | Aumenta bastante o escopo, o balanceamento e o risco de afastar o modo da sinuca |

**Escolha: alternativa B.** Ela corrige o núcleo da experiência sem criar sistemas paralelos ao restante do jogo.

## Visão do modo planejado

### Loop principal

1. Ler o tema técnico do setor e as três rotas iniciais.
2. Escolher uma rota: segura, técnica ou de pressão.
3. Ler um contrato curto: ação, condição de falha, meta de estrelas e recompensa.
4. Jogar uma prova de 30 a 90 segundos.
5. Receber diagnóstico específico da habilidade usada.
6. Continuar, recuperar margem de erro ou aceitar mais risco.
7. Enfrentar um chefe que combina as habilidades praticadas no setor.
8. Avançar para o próximo setor e manter a busca pelo melhor percurso e pontuação.

### Duração e ritmo

- Cada setor mantém sete etapas jogadas e deve durar de 7 a 12 minutos.
- A partida salva após cada nó; sair do aplicativo não conta como derrota.
- Cada run começa com **3 pontos de fôlego**, um estado temporário da run, sem compra e sem conversão em moeda.
- Falhar consome um ponto e permite repetir a mesma seed ou escolher treino.
- A run termina quando o fôlego chega a zero.
- Um caminho de recuperação pode restaurar um ponto, até o máximo de três, em troca de abrir mão de uma rota de maior pontuação.

Esse modelo preserva tensão e high score, mas permite aprender e se recuperar. O treino continua sem recompensa e sem consumir fôlego.

## Estrutura dos setores

O mapa continua limitado a 16 nós. A distribuição planejada é `[3, 3, 3, 2, 2, 2, 1]`, com até três opções na entrada e uma escolha por camada.

Cada setor possui:

- **Tema técnico:** a habilidade principal que dá identidade ao setor.
- **Regra de setor:** uma alteração simples e visível que produz decisões entre tacadas.
- **Duas habilidades de apoio:** usadas para variar sem quebrar o aprendizado.
- **Três rotas:** segura, técnica e pressão.
- **Ponto de recuperação:** sacrifica pontuação/recompensa para recuperar fôlego.
- **Prova final:** combina o tema e uma habilidade de apoio já apresentadas.

### Função das sete etapas

| Etapa | Função de design |
|---|---|
| 1. Escolha | Apresenta claramente as três rotas e seus riscos |
| 2. Introdução | Isola a técnica principal em uma leitura simples |
| 3. Prática | Repete a técnica em outra geometria, sem repetir a experiência |
| 4. Combinação | Junta a técnica principal a uma habilidade de apoio |
| 5. Decisão | Oferece recuperação, domínio técnico ou pressão por tempo |
| 6. Preparação | Antecipação curta da regra que aparecerá no chefe |
| 7. Chefe | Examina apenas regras que o setor já ensinou |

### Rotas

| Rota | Leitura | Exigência | Recompensa |
|---|---|---|---|
| Controle | Margens maiores, sem relógio agressivo | Execução consistente | Base |
| Técnica | Geometria mais exigente e meta de posição | Domínio de efeito, tabela ou branca | Cerca de 20% acima da base |
| Pressão | Tempo, sequência ou condição de falha mais dura, sempre com a mira preservada | Decisão rápida e execução limpa | Cerca de 35% acima da base |

O mapa mostrará família, dificuldade em quatro eixos, recompensa e condição de falha dos próximos dois nós alcançáveis. Assim, a escolha tem informação e consequência.

## Famílias de desafio

Estas famílias usam somente capacidades compatíveis com a física atual. Salto e massé ficam fora enquanto não existirem suporte e validação confiáveis.

| Família | Decisão principal | Exemplos de prova | Métrica própria |
|---|---|---|---|
| Corte Cirúrgico | Escolher linha e espessura do contato | Cortes progressivos, bola junto à tabela, caçapa chamada | Acerto, tacadas e faltas |
| Zona da Branca | Preparar a jogada seguinte | Parar em círculo, cruzar uma linha, terminar em setor seguro | Distância ao centro da zona |
| Ritmo de Mesa | Equilibrar velocidade e segurança | Cada encaçapada recupera tempo; falta aplica penalidade | Bolas, tempo e sequência |
| Rota Numerada | Planejar ordem e posição | Sequências de 3 a 6 alvos, com duas rotas válidas | Ordem, eficiência e posição final |
| Entre Tabelas | Ler banks e kicks | Alvo após tabela, branca tabela antes do contato, saída por ângulo | Uso válido de tabela e tentativas |
| Guarda Fechada | Executar defesa | Esconder a branca, separar bolas, evitar linha direta | Área de ocultação e distância de segurança |
| Efeito Preciso | Aplicar stop, follow, draw ou lateral com propósito | Encaçapar e levar a branca à zona indicada | Efeito exigido e posição final |
| Toque de Seda | Dosar força | Parar antes da tabela, atravessar portal de velocidade, aproximação | Velocidade e posição ao repouso |
| Saída de Emergência | Recuperar uma posição ruim | Kick obrigatório, alvo parcialmente bloqueado, safety de resgate | Solução válida e controle da branca |
| Mesa Crescente | Administrar pressão acumulada | Novos alvos entram por marcos previsíveis; boas sequências atrasam a próxima entrada | Sobrevivência, bolas e sequência |

### Biblioteca da primeira entrega

- 6 famílias essenciais na primeira versão: Corte Cirúrgico, Zona da Branca, Ritmo de Mesa, Rota Numerada, Entre Tabelas e Efeito Preciso.
- 5 gramáticas de layout curadas por família, totalizando 30 bases realmente distintas.
- 3 faixas por gramática: introdução, domínio e combinação.
- Guarda Fechada, Toque de Seda, Saída de Emergência e Mesa Crescente entram na segunda expansão depois que as métricas necessárias forem confiáveis.

Uma gramática descreve função e relações geométricas — ângulo, distância, rota de caçapa, corredor e zona de saída. Ela não é apenas uma lista fixa de coordenadas com jitter.

## Regras de setor originais

Cada setor escolhe uma regra compatível com o tema. Exemplos para a biblioteca inicial:

- **Janela Móvel:** a zona válida da branca alterna entre duas posições conhecidas após cada encaçapada.
- **Pulso do Relógio:** encaçapadas limpas recuperam alguns segundos; faltas retiram tempo.
- **Linha de Ouro:** a pontuação extra exige terminar a branca do lado indicado da mesa.
- **Caçapa em Foco:** uma caçapa vale bônus durante uma tacada e depois muda seguindo ordem visível.
- **Sequência Aberta:** o jogador escolhe entre dois próximos alvos, mas a escolha fecha o outro.
- **Mesa Impecável:** uma sequência sem falta aumenta o multiplicador; o erro reduz pontos, sem encerrar imediatamente.

As regras devem ser determinísticas, comunicadas antes da prova e nunca alterar a resposta do touch, a precisão da mira ou a física.

## Dificuldade e progressão

### Quatro eixos separados

Cada desafio recebe níveis de 1 a 5 em:

- **Execução:** ângulo, distância, tamanho da zona e tolerância.
- **Planejamento:** número de passos e dependência da posição anterior.
- **Pressão:** tempo, sequência e custo do erro.
- **Restrições:** tabela, efeito, ordem, caçapa ou obstáculos físicos estáticos.

O modal mostra esses eixos com palavras e barras, sem um decimal abstrato como `DIFICULDADE 3.47`.

### Curva por ciclos

- Um ciclo de quatro setores segue: introduzir → desenvolver → combinar → examinar.
- O ciclo seguinte aumenta primeiro a complexidade geométrica e a combinação de habilidades.
- Ao atingir limites justos de precisão, a progressão passa a alternar composição, rota e pressão; não reduz indefinidamente zonas nem aumenta indefinidamente o relógio ou o número de bolas.
- Chefes possuem orçamento de dificuldade fixo. Se a geometria é difícil, o tempo e as restrições devem recuar.
- Seeds impossíveis ou abaixo do padrão de qualidade são descartadas antes de aparecer ao jogador.

## Geração e anti-repetição

### Processo

1. O planejador do setor escolhe tema, regra, habilidades de apoio e curva das sete etapas.
2. Cada nó solicita uma família e um papel pedagógico, em vez de sortear livremente um tipo.
3. A família escolhe uma gramática compatível.
4. A gramática gera relações geométricas dentro de faixas validadas.
5. O gerador registra a solução pretendida e as métricas esperadas.
6. O validador testa limites, sobreposição, linha, caçapa, condição de vitória e incompatibilidades.
7. Um avaliador de novidade compara o candidato com o histórico recente.
8. O setor só é aceito se a sequência completa tiver variedade, progressão e chefe coerente.

### Impressão semântica

A impressão de um desafio deve incluir:

- família e verbo principal;
- papel no setor;
- gramática geométrica;
- faixa de ângulo e distância;
- tipo e tamanho de zona;
- caçapa ou região-alvo;
- ritmo e condição de falha;
- habilidade dominante e de apoio;
- restrição principal;
- faixa de quantidade de bolas.

Trocar número, seed, cor ou pequeno jitter não conta como variedade. Dentro de um setor, a repetição da técnica só é aceita quando muda de função: introdução → prática → combinação → exame.

## Pontuação, estrelas e feedback

### Contrato antes de jogar

O modal terá esta ordem:

1. nome específico da prova;
2. ação necessária;
3. condição que encerra ou penaliza;
4. critérios exatos de 1, 2 e 3 estrelas;
5. fôlego atual e efeito da derrota;
6. recompensa;
7. jogar, treinar ou voltar.

### Avaliação por família

- **1 estrela:** concluir o contrato.
- **2 estrelas:** atingir o par específico da família.
- **3 estrelas:** atingir a meta de domínio anunciada.

Exemplos de terceira estrela: terminar a 8 cm do centro da zona, manter sequência perfeita, concluir 12 segundos abaixo do limite ou usar a tabela exigida sem falta. Cada resultado explica exatamente o que faltou: “a branca parou 6 cm fora da zona” ou “1,4 s acima da meta”.

A pontuação total combina conclusão, domínio, rota e fôlego preservado. Repetir treino e reiniciar antes da primeira tacada não concede pontos ou recompensa.

## Recompensas e economia

- Usar apenas moedas, XP, cosméticos, títulos e emblemas existentes.
- Definir um orçamento por minuto e por taxa esperada de sucesso, compartilhado com `EconomyBalance`.
- Aplicar teto de recompensa base após a faixa avançada; setores posteriores aumentam prestígio e pontuação, não moedas sem limite.
- Conceder o maior bônus permanente no primeiro chefe vencido de cada marco.
- Repetições da mesma seed mantêm estrelas e recorde, mas não multiplicam recompensas permanentes.
- Nós de recuperação entregam pouca ou nenhuma moeda porque seu valor é o fôlego.

## UX e Android

- Manter até 16 nós e áreas de toque de pelo menos 68 px.
- Mostrar detalhes dos próximos dois nós em um painel simples; nós distantes exibem apenas família e rota.
- Usar nomes claros para a condição de falha e ícones acompanhados de texto.
- Oferecer “REPETIR” diretamente no resultado, preservando seed e configuração.
- Exibir a dica após a primeira falha; oferecer demonstração após a terceira falha total na mesma prova.
- Gerar o próximo setor de forma incremental entre frames ou enquanto o jogador lê o resultado. Nenhum trabalho pesado entra em `_process()`.
- Cachear textos, métricas e geometria do mapa; atualizar HUD somente quando fôlego, tempo, objetivo ou pontuação mudarem.
- Preservar mira, área de toque e precisão física em LOW, MEDIUM e HIGH. A escala gráfica só pode reduzir efeitos secundários.

## Plano técnico por fase

### Fase 0 — Linha de base e instrumentação

**Classificação: essencial.**

- Registrar em debug família, seed, rota, tentativas, motivo da falha, estrelas, duração, abandono e geração/fallback.
- Medir tempo de geração de setor, frame time, memória e tamanho do save.
- Criar uma matriz das 13 provas atuais, marcando quais são distintas, sobrepostas ou inválidas como família.

Arquivos principais: `challenge/challenge_content.gd`, `challenge/challenge_save_data.gd`, `autoload/challenge_mode_manager.gd` e testes do modo.

### Fase 1 — Vertical slice de maestria

**Classificação: essencial.**

- Introduzir os quatro eixos de dificuldade.
- Implementar três famílias completas: Corte Cirúrgico, Zona da Branca e Ritmo de Mesa.
- Criar cinco gramáticas por família e uma solução pretendida por prova.
- Adicionar avaliação específica, critérios visíveis de estrelas e feedback de resultado.
- Criar um setor fechado que percorra introdução, prática, combinação e chefe.

Esta fase valida diversão e leitura antes de ampliar conteúdo.

### Fase 2 — Run e decisões de rota

**Classificação: essencial.**

- Alterar o mapa para três rotas iniciais e papéis explícitos por camada.
- Adicionar fôlego, repetição da mesma seed e ponto de recuperação.
- Exibir os próximos dois nós e o contrato completo antes de jogar.
- Preservar save e migrar runs antigas para um estado válido.

Arquivos principais: `challenge/challenge_map_generator.gd`, `challenge/challenge_save_data.gd`, `autoload/challenge_mode_manager.gd`, `ui/challenge_map_view.gd` e `ui/app.gd`.

### Fase 3 — Biblioteca inicial e anti-repetição

**Classificação: importante.**

- Completar as seis famílias da primeira entrega.
- Chegar a 30 gramáticas curadas e suas faixas.
- Substituir sorteio livre por planejamento pedagógico do setor.
- Implementar impressão semântica, cotas de variedade e validação do setor completo.
- Transformar chefes em exames coerentes com o tema.

Arquivos principais: novo catálogo de famílias/gramáticas, `challenge/challenge_generator.gd`, `challenge/challenge_validator.gd` e `challenge/challenge_content.gd`.

### Fase 4 — Balanceamento, economia e acabamento

**Classificação: importante.**

- Integrar orçamento por minuto com `EconomyBalance`.
- Aplicar teto de recompensa e proteção contra repetição/farm.
- Refinar nomes, descrições, ícones, tutorial e resultado.
- Ajustar dificuldade com sessões reais nos quatro eixos.
- Validar layout compacto e touch em Android.

### Fase 5 — Expansão controlada

**Classificação: opcional após a primeira versão estável.**

- Adicionar Guarda Fechada, Toque de Seda, Saída de Emergência e Mesa Crescente.
- Adicionar regras de setor somente quando cada uma criar uma decisão inédita.

## Mudanças arquiteturais previstas

### Reutilizar

- `PoolSimulation` para toda física e captura de eventos de tacada.
- `ChallengeModeManager` para ciclo, save e recompensas.
- `ChallengeMapView` para desenho e touch do mapa.
- `SaveService`, `ProgressionManager`, `CosmeticManager` e `EconomyBalance`.
- Validador e pipeline determinístico atuais como base.

### Criar ou separar

- `challenge/challenge_family_catalog.gd`: dados das famílias, regras e gramáticas.
- `challenge/challenge_sector_planner.gd`: tema, curva pedagógica e rotas.
- `challenge/challenge_novelty.gd`: impressão e pontuação semântica.
- `challenge/challenge_metrics.gd`: avaliação específica por família.

Essa separação evita transformar o gerador atual em um único arquivo difícil de testar. Não exige trocar a arquitetura geral do projeto.

## Critérios de aceite

### Game design e conteúdo

- As seis famílias iniciais produzem decisões e métricas distintas.
- Nenhum chefe introduz regra não ensinada no setor.
- Nenhuma sequência de 12 nós repete a mesma experiência sem função pedagógica explícita.
- Os três caminhos têm escolha mensurável; em playtest, nenhum domina mais de 60% das escolhas por ser obviamente superior.
- Jogadores conseguem explicar ação e condição de falha após até cinco segundos no modal.
- Uma derrota permite aprendizado e retorno imediato, sem eliminar toda a run no primeiro erro.

### Geração e correção

- Mesma seed, versão e configuração produzem o mesmo setor.
- Lote de 1.000 setores: zero layouts inválidos e zero condições incompatíveis.
- Fallbacks abaixo de 1%; qualquer família acima desse índice deve ser corrigida antes da entrega.
- A validação cobre relações geométricas, regras, alvo, ordem, zonas, tempo e solução pretendida.
- Saves antigos migram sem perda de cosméticos, recordes, moedas ou XP.

### Balanceamento

- Taxa de conclusão alvo por rota: Controle 65–80%, Técnica 45–65%, Pressão 30–50% nos testes do público correspondente.
- Recompensa por minuto fica dentro de ±10% do orçamento definido para os outros modos.
- Repetir uma seed não permite recompensa permanente ilimitada.
- O `rating` e a recompensa deixam de crescer sem relação com a dificuldade real.

### Android e qualidade técnica

- Nenhum spike atribuível à geração ultrapassa o orçamento de 16,6 ms na meta de 60 FPS ou 33,3 ms na meta de 30 FPS.
- Sem atualização redundante de HUD, busca recorrente na `SceneTree` ou criação/destruição por frame.
- Touch, mira e força mantêm resposta imediata em aparelhos de entrada e intermediários.
- A cena principal, o início desde processo fechado, uma run completa, derrota/retentativa, treino, avanço de setor e reload de save são executados de forma real.
- Debugger, saída e logs finais ficam com zero warnings do projeto e zero erros reais.

## Fora da primeira implementação

- Multiplayer, ranking online, desafios diários globais e fantasmas.
- Nova moeda, loja, inventário, cartas, vantagens acumuláveis ou Battle Pass.
- Reescrita de física, IA, carreira, história ou demais modos.
- Salto, massé e outras técnicas que a física atual não valida com segurança.
- Geração por machine learning ou conteúdo textual aleatório.

Esses itens só devem voltar ao planejamento se uma futura meta de produto os exigir.
