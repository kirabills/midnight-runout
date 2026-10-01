# Estudo e planejamento do sistema de missões

Estado: **planejamento para avaliação**. Este documento não autoriza implementação e não altera regras, interface, economia nem saves do jogo.

## Decisão recomendada

Evoluir o sistema atual, sem criar um segundo gerenciador de missões. O objetivo é transformar a grande quantidade de objetivos já existente em uma jornada legível de aprendizado, prática e maestria da sinuca. Missões devem acompanhar a partida que o jogador queria jogar; algumas podem sugerir uma técnica, mas nenhuma deve exigir sabotagem da jogada, modo ainda bloqueado ou uma rotina diária obrigatória para não perder progresso importante.

Prioridade de produto: **objetivos alcançáveis e interessantes → progresso confiável → recompensa íntegra → apresentação clara → expansão de conteúdo**. No Android, toda atualização deve continuar orientada a eventos, sem cálculo de missão por frame.

## 1. O que a pesquisa indica

| Sistema observado | Acerto relevante | Risco observado / lição para Midnight Runout |
|---|---|---|
| Destiny 2 — Orders | Objetivos recebidos automaticamente, compatíveis com a atividade atual e com sessões curtas ou longas. | A própria Bungie descreve o custo de obrigar o jogador a trocar de atividade ou configuração para progredir; aqui, não devemos obrigar a entrar em outro modo só para completar a rotação. [Fonte oficial](https://www.bungie.net/7/en/News/Article/twid_10_23_2025). |
| Fortnite: Save the World — Weekly Quests | Recompensa adicional por ações que o jogador já pratica, com dificuldade apropriada ao avanço na campanha. | Missão semanal não deve pedir uma habilidade ou modo fora do alcance atual. [Fonte oficial](https://www.fortnite.com/news/save-the-world-v9-0-design-chat). |
| Warframe — revisão de desafios | Redução de exigências excessivas e inclusão de explicações de “como fazer” em desafios de entrada. | Se uma técnica é difícil, a missão precisa ensinar ou apontar treino, não apenas multiplicar a meta. [Fonte oficial](https://www.warframe.com/en/news/173). |
| Google Play Games — conquistas | Conquistas incrementais devem mostrar progresso; nomes e descrições devem ser claros, e conquistas ocultas usadas com parcimônia. | As conquistas internas já existem; integração com Google Play é uma decisão separada, não pré-requisito deste plano. [Guia oficial](https://developer.android.com/games/pgs/achievements). |
| Pesquisa sobre motivação em jogos | Autonomia, competência e conexão social estão associadas a melhor experiência e intenção de continuar jogando. | Usar missões como escolha e feedback de domínio, não como pressão para “bater ponto”. Esta é uma inferência de design a partir do estudo, não uma promessa de retenção. [Ryan, Rigby e Przybylski, 2006](https://www.rochester.edu/warner/lida/wp-content/uploads/2022/11/02bfe513dd59366750000000.pdf). |

### Síntese aplicável ao jogo

Uma boa missão responde, antes da partida: **o que fazer, onde vale, qual técnica exige, como o progresso será medido e o que se ganha**. Depois da partida, mostra o que contou e por quê. O sistema precisa oferecer três níveis simultâneos: progresso acessível para quem está começando, variação para quem joga regularmente e metas de maestria para quem quer treinar técnicas.

Há uma diferença importante entre **variedade de texto** e **variedade de decisão**. “Encaçape 3/5/10 bolas” ocupa três cartões, mas não cria três experiências. Missões mais fortes mudam a intenção da jogada de forma segura e compreensível: posicionar a branca, fazer uma bola após tabela, concluir uma partida limpa, recuperar uma desvantagem, ou dominar um modo especial que já esteja desbloqueado.

## 2. Auditoria do projeto atual

Inspeção em 21/09/2026 dos arquivos data/mission_catalog.gd, data/mission_content.gd, autoload/mission_manager.gd, gameplay/mission_match_tracker.gd, autoload/progression_manager.gd, ui/mission_screen.gd e dos testes de missões.

### Base existente a preservar

- Há **56 missões diárias, 45 semanais, 32 mensais e 107 conquistas curadas**. O gerador possui **2.025 combinações válidas** entre 2.184 combinações possíveis. A rotação seleciona **4 diárias, 4 semanais e 3 mensais**.
- O catálogo cobre partidas rápidas, história, liga, torneio, desafio e modos especiais, além de objetivos genéricos. Inclui tacadas legais, bolas encaçapadas, tabela, efeito, abertura, contato com tabela, faltas e outras métricas.
- A coleta de métricas nasce da simulação da partida; o progresso é consolidado por atividade, e não calculado continuamente na interface. Isso é uma boa base para Android.
- O gerenciador salva progresso, rotaciona períodos, guarda histórico, evita parte da repetição, reconhece IDs de evento para impedir contagem duplicada e possui reivindicação de recompensa com rollback.
- A tela já apresenta categorias, progresso, dificuldade e recompensa. Sua reconstrução é distribuída entre frames, evitando um pico grande na troca de aba.
- Há testes automatizados para catálogo, rotação, progresso, recompensas, relógio, persistência e métricas de partida.

### Pontos que exigem validação antes de alterar

| Tema | Evidência / hipótese | Verificação necessária |
|---|---|---|
| Acessibilidade da rotação | A seleção considera diversidade e histórico, mas não há filtro explícito por modo desbloqueado, nível ou habilidade do perfil. | Simular perfis novos, intermediários e avançados por muitos períodos; contar cartões impossíveis ou inadequados. |
| Clareza no celular | A captura real em 1280×720 mostra muita área ocupada pelo cabeçalho e, inicialmente, aproximadamente um cartão por tela. | Testar telefones pequenos e sessões reais; medir tempo até encontrar “o que posso fazer agora?” e “o que já posso resgatar?”. |
| Resgate após virada de período | O resgate verifica o período esperado; ao virar o período, o cartão anterior deixa de ser ativo. | Definir explicitamente se recompensa concluída e não reivindicada expira ou ganha prazo de resgate; testar sem alterar save antigo. |
| Relógio do aparelho | O estado resiste a retrocesso usando o último horário, mas um salto grande para o futuro pode antecipar períodos. | Testar mudança manual de data, viagem de fuso, suspensão longa e retorno offline; decidir política proporcional sem depender de backend. |
| Equilíbrio econômico | Várias missões podem progredir na mesma partida, somando moedas e XP à recompensa normal. | Simular renda por 5, 15 e 30 minutos de jogo e compará-la aos preços e fontes atuais; não inventar tetos antes desse levantamento. |
| Idempotência | Há histórico limitado aos últimos 220 IDs de evento. | Testar repetição de eventos após crash, retomada, virada de período e múltiplos fluxos de conclusão. |
| Consistência entre modos | O rastreador da partida e o fluxo de desafio entregam eventos por caminhos diferentes. | Matriz real de todos os modos, inclusive jogador/IA começando, derrota, abandono e treino; confirmar exatamente o que conta. |
| Rotação reproduzível | Há ordenação determinística por período. | Confirmar seleção igual após fechar e reabrir o processo, em instalação limpa e em diferentes plataformas/versões. |

Esses itens são **riscos ou oportunidades de projeto**, não afirmações de defeito reproduzido.

## 3. Modelo de missões proposto

### Famílias e função de cada uma

| Família | Papel | Exemplos adequados | Regra de exposição |
|---|---|---|---|
| Aprendizado | Ensinar uma técnica verificável. | Primeira tacada legal; encaçapar após contato com tabela. | Só quando o modo está acessível; oferecer explicação/treino quando necessário. |
| Prática recorrente | Recompensar o jogo normal sem ditar o estilo de toda partida. | Concluir partidas; encaçapar bolas; manter partidas sem faltas. | Pelo menos um objetivo acessível na rotação diária. |
| Escolha técnica | Convidar a explorar uma habilidade específica. | Tabela, efeito, controle da branca ou recuperação. | Oferecer escolha; não tornar esse objetivo necessário para toda recompensa diária. |
| Maestria | Registrar feitos raros e domínio de longo prazo. | Sequências, vitórias limpas e desafios técnicos difíceis. | Principalmente conquistas permanentes; progresso visível, salvo spoilers. |
| Narrativa | Dar contexto e consequência ao modo história. | Objetivo ligado a rival/capítulo, quando houver medição real. | Somente na história; não levar diálogo ou requisito narrativo a partidas rápidas/especiais. |
| Modo especial | Mostrar uma faceta genuína de um modo. | Meta compatível com as regras próprias do modo. | Apenas se desbloqueado e com rastreamento validado nesse modo. |

Não usar “jogar sem prazer para cumprir tarefa” como definição de dificuldade. Não criar missão que premie falta intencional, derrota deliberada, espera artificial, manipulação do relógio, ou consumo de moeda real. Evitar depender de um cosmético/taco específico para cumprir objetivos.

### Rotação sugerida, sujeita à simulação

Manter inicialmente o volume atual (4/4/3) e reorganizar **a qualidade da seleção**, não aumentar o número de cartões. Uma diária deve poder ser concluída no jogo normal; outra pode ensinar uma técnica acessível; outra pode variar conforme os modos disponíveis; a última oferece um desafio opcional. Semanais combinam continuidade e domínio leve; mensais são marcos amplos, não uma soma exaustiva de tarefas diárias. Conquistas continuam permanentes.

Elegibilidade deve ser calculada com dados reais do perfil: modos desbloqueados, estágio de história, acesso a regras especiais e capacidades de rastreamento. Antes de sortear, classificar os objetivos por “válido agora”; depois aplicar diversidade. Se o conjunto filtrado ficar pequeno, recorrer a objetivos universais comprovadamente mensuráveis. **Nunca apagar progresso antigo ao introduzir esse filtro.**

### Contrato de uma missão

Cada definição deve ter ID estável, categoria, família, modo(s) elegíveis, condição de desbloqueio, métrica e origem da métrica, alvo, regra de contagem, dificuldade, texto curto, explicação “como fazer”, recompensa, tratamento do término do período e versão de conteúdo. O ID não deve mudar só porque o título ou a recompensa mudou. Mudanças semânticas precisam de migração explícita ou de um novo ID.

O texto deve expressar o critério observável: por exemplo, “Encaçape 2 bolas após tocar uma tabela na mesma tacada” é mais testável que “Jogue com estilo”. Se a partida não contou, mostrar uma razão curta quando for possível: modo não elegível, tacada irregular ou período encerrado.

## 4. Experiência do jogador

1. **Antes de jogar:** hub compacto mostra prioridades, objetivos que cabem no modo escolhido, progresso e recompensas a resgatar. Um cartão destacado pode funcionar como objetivo pessoal, sem exigir “aceitar” uma missão antes da partida.
2. **Durante a partida:** no máximo uma indicação discreta e contextual, fora da área de mira e dos controles. A atualização deve ocorrer somente em evento relevante; nenhuma animação ou texto repetido por frame.
3. **Após a partida:** o resultado compartilhado mostra deltas reais (“+1/3 tacadas de tabela”) e missões concluídas; resgate pode continuar na tela de missões. Não exibir missão como concluída antes de o evento ser confirmado e salvo.
4. **Na virada do período:** mostrar horário/localização do reset de modo compreensível e uma política clara para recompensas concluídas. Evitar perder recompensa sem aviso.
5. **Conquistas:** ordenar por relevantes, em andamento, concluídas e raras; preservar segredos apenas onde a descoberta melhora a experiência. Não despejar 107 cartões na primeira vista.

Referência visual obrigatória para uma futura implementação: a interface e qualquer preview devem refletir **as definições, progressos, recompensas e modos reais** do jogador. Não criar mockup que promete um objetivo inexistente. Checar 1280×720, 800×480 e 844×390, touch com área mínima atual, contraste e nomes longos em português.

## 5. Arquitetura recomendada, sem trabalho por frame

Fluxo-alvo: **evento real de tacada/partida → resumo canônico da atividade → validação de modo e ID → avanço das missões elegíveis → gravação transacional → sinal de progresso para UI/resultado**.

- Reutilizar o rastreador de partida e MissionManager. Uma missão consulta métricas já produzidas; ela não faz varreduras na SceneTree nem recalcula física.
- Centralizar o contrato do evento de conclusão usado por partidas normais e desafios. Campos obrigatórios: ID único, modo, resultado, duração, métricas de tacada agregadas e identidade do jogador local. Treino, abandono, partida inválida e partida online exigem política explícita antes de contar.
- Para modos especiais, definir uma tabela de cobertura: cada métrica tem produtor, instante de consolidação, regra de elegibilidade e teste de ponta a ponta. Objetivo que não pode ser medido corretamente não entra na rotação.
- Separar “prévia de progresso durante a partida” de “progresso confirmado no save”. Caso se queira feedback ao vivo, usar contadores locais do rastreador e só confirmar no encerramento válido.
- Tornar recebimento de evento e pagamento resistentes a repetição/interrupção. Preservar comportamento offline e migração de saves. Não pressupor servidor, login ou sincronização em nuvem.
- Cachear elegibilidade por perfil/período e invalidar em desbloqueio ou mudança de progressão. Não recalcular listas em _process() nem criar nós repetidamente.

## 6. Economia e critérios de conteúdo

Antes de mudar valores, medir todas as fontes de moedas/XP e preços atuais. Simular jogadores novos e veteranos com sessões de 5, 15 e 30 minutos, vários modos, vitórias e derrotas. Avaliar **recompensa por minuto**, não apenas por cartão; uma mesma partida pode concluir vários. Ajustar recompensas depois da simulação, com limites ou distribuição se necessário, sem introduzir moeda nova.

Cada proposta de missão passa por cinco perguntas:

1. É possível no modo e no estágio atual do jogador?
2. A ação corresponde a uma técnica ou decisão significativa?
3. A métrica a reconhece sem falso positivo ou falso negativo?
4. A meta cabe no período e no tempo de sessão pretendido?
5. A recompensa é justa frente ao tempo, dificuldade e demais fontes de renda?

Objetivos gerados devem ser tratados como complemento. Um gerador com milhares de combinações não substitui auditoria humana de legibilidade, diversão e viabilidade. Recomenda-se uma pequena amostra curada por família e estágio de habilidade antes de ampliar o catálogo.

## 7. Plano de execução futuro

**Nenhuma etapa abaixo foi autorizada para implementação neste pedido.** A ordem limita retrabalho e permite aprovar cada entrega separadamente.

| Etapa | Entrega | Aceite verificável | Tamanho relativo |
|---|---|---|---|
| 0 — Inventário e baseline | Matriz de todos os objetivos: fonte da métrica, modo, desbloqueio, duração estimada, recompensa e risco; captura de uso no Android. | Sem objetivo “órfão”; catálogo, economia e UX atuais medidos; relatório de frame time e warnings. | M |
| 1 — Confiabilidade e elegibilidade | Contrato de evento, cobertura de todos os modos, seleção por acesso do perfil, fallback universal, política de período/resgate. | Testes de todos os modos, save antigo preservado, nenhuma rotação impossível nos perfis simulados, duplicação de evento/pagamento impedida. | L |
| 2 — Curadoria e balanceamento | Revisão das missões diárias/semanais/mensais, escalada de aprendizado, alvos e recompensas por sessão. | Cada missão passa pelas cinco perguntas; simulação de renda não distorce preços atuais; nenhum objetivo incentiva jogar mal. | L |
| 3 — Descoberta e feedback | Hub mais objetivo, prioridade de resgate, indicação contextual e resumo de progresso na tela de resultado. | Jogador acha uma meta viável e entende seu progresso; touch/mira intactos; UI responsiva nos três tamanhos de referência. | M |
| 4 — Conquistas e história | Ordenação/progressão de conquistas, raridade/segredos, objetivos narrativos exclusivos do modo história. | 107 conquistas auditadas; sem diálogo narrativo nos demais modos; títulos e cosméticos obtidos permanecem válidos. | M |
| 5 — Validação e liberação | Regressão completa, perfis antigos, relógio/offline, economia, acessibilidade e desempenho Android. | Cena principal e fluxo real de missões sem warning/erro; sem spikes relevantes, travas de IA ou atraso perceptível de touch; nenhuma APK/AAB gerada sem pedido expresso. | M |

### Testes essenciais quando a implementação for aprovada

- Simulação de muitos ciclos diários/semanais/mensais por estágio de progressão, incluindo saves migrados; cobertura de modos desbloqueados e fallback.
- Partida real em cada modo: humano começa, IA começa, vitória, derrota, abandono, treino, retomada e desafio especial.
- Métricas de tabela, efeito, faltas e bola encaçapada com casos de borda físicos; comparação entre o resumo do rastreador e o progresso exibido.
- Mesmo evento enviado duas vezes; resgate repetido; crash entre progresso, save e pagamento; virada de período com recompensa concluída.
- Relógio adiantado/atrasado, fuso, aplicativo suspenso e retomado offline.
- Abertura da tela, troca de abas, muitos cartões, resgate e retorno ao jogo em aparelhos Android de entrada/intermediários; frame time, memória, alocações, draw calls e latência do touch.
- Execução real da cena principal, fluxo afetado, Debugger, saída e logs recentes limpos. Headless sozinho não basta.

## 8. Decisões que precisam de aprovação antes da implementação

1. **Resgate no vencimento:** conceder automaticamente a recompensa já concluída, oferecer prazo de resgate, ou fazê-la expirar com aviso prévio? Recomendação: não punir quem concluiu uma missão só por não abrir o menu.
2. **Conteúdo por perfil:** missões de modos especiais aparecem apenas quando desbloqueados? Recomendação: sim; mostrar metas futuras apenas numa seção de conquistas, sem ocupar a rotação.
3. **Progresso em partidas interrompidas:** só confirmar ao terminar uma partida válida ou permitir crédito parcial? Recomendação inicial: consolidar ao fim, salvo modo que já defina conclusão parcial.
4. **Partidas online/amistosas/treino:** quais concedem progresso e recompensa? Definir depois de auditar risco de repetição/exploração; não pressupor que todos os modos são equivalentes.
5. **Notificação durante o jogo:** nenhuma, ícone discreto ou um objetivo fixado? Recomendação: opção discreta e desativável, nunca sobre a mesa ou a mira.

## Fora de escopo por enquanto

Novo backend, passe de temporada, moeda adicional, compra de troca de missão, ranking competitivo por missões, integração Google Play Games, geração por IA em runtime e uma segunda camada de física/telemetria. Esses recursos aumentam custo, risco e manutenção sem resolver o problema principal de adequação e clareza.

## Verificação deste estudo

Foi aberta a cena real de missões e examinada sua apresentação em 1280×720; a suíte atual de missões reportou **0 falhas**, com as contagens citadas acima. Isso confirma o estado observado da base, **não** valida as mudanças propostas, que ainda não existem. Este pedido produziu apenas este documento; não houve alteração do jogo nem geração de APK/AAB.
