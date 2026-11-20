# Liga competitiva offline

A Liga usa CareerManager, CareerSeasonManager e CareerRankingManager existentes. O circuito tem seis divisões, 12 jogadores por divisão e 72 competidores locais. O ranking do circuito não representa jogadores online.

## Partidas e playoffs

Cada temporada tem 22 rodadas em turno e returno. Novas temporadas usam melhor de três frames: o confronto termina quando um lado vence dois. Temporadas já salvas mantêm as regras dos seus confrontos, inclusive melhor de sete. O placar vem dos frames realmente disputados na mesa, aparece no HUD e é salvo entre frames. Sair durante um frame permite repetir somente esse frame; os frames anteriores continuam registrados.

Vitórias valem três pontos na tabela. Os três primeiros sobem diretamente. Do quarto ao sétimo, disputam semifinais (4º × 7º e 5º × 6º) e uma final de acesso em melhor de cinco. O jogador disputa seus próprios playoffs na mesa. Somente confrontos entre NPCs usam a simulação estatística determinística. A temporada não pode encerrar enquanto houver um playoff pendente do jogador. Os quatro últimos são rebaixados, exceto na divisão inicial. A Elite Mundial não tem playoffs de acesso.

A dificuldade e a personalidade apresentadas antes do confronto são as mesmas usadas pela IA. Os atributos numéricos do elenco alimentam a simulação dos NPCs; a interface não os apresenta como parâmetros individuais da IA em mesa.

## Classificação e interface

A tabela mostra os 12 participantes, com partidas, vitórias, derrotas, saldo de frames e pontos. As zonas distinguem título, promoção direta, playoffs e rebaixamento. O ranking do circuito é paginado e oferece acesso à posição do jogador; cabeçalho e ordenação usam a mesma pontuação do elenco.

Visão geral, tabela, partidas, ranking e histórico ficam no mesmo hub. O calendário mostra adversários, placares reais e chaveamento dos playoffs. A interface usa rolagem por toque e mantém áreas de toque de pelo menos 52 unidades. Em telas compactas, o botão de início fica no cabeçalho para liberar espaço vertical.

## Gravação, XP e recompensas

O estado competitivo versão 7 fica dentro do perfil central existente. A normalização preserva a temporada, suas regras, os adversários, a tabela, o calendário, o histórico e um checkpoint correspondente ao confronto atual. IDs combinam temporada e confronto, impedindo colisões de XP entre temporadas.

Preparação, frames e troca de temporada usam gravação assíncrona na interface. A thread recebe snapshots e serviços de arquivo RefCounted; não acessa cenas, Nodes ou física. Escritas atômicas são serializadas por mutex e preservam os checksums, a recuperação do temporário e o backup. A sincronização de perfil aguarda a gravação local.

XP, estatísticas globais, histórico de partidas, missões, eventos e recompensas da temporada são confirmados junto com o resultado. Callbacks repetidas não avançam outro confronto nem entregam recompensas de uma partida comum. Falha na gravação central restaura o estado anterior e permite repetir a confirmação. A cópia de compatibilidade pode falhar depois de um commit central bem-sucedido sem invalidar o progresso já durável.

Recompensas existentes usam a carteira e o inventário cosmético atuais. O histórico informa o que foi entregue; IDs por temporada impedem repetição. XP e ranking continuam sendo sistemas distintos.

## Verificação

- `tests/run_league_flow_tests.gd`: inicialização completa da cena principal, navegação real, criação de mesa, dificuldade, vitória e derrota por frames, falha de escrita, restauração, repetição, retomada, ranking e playoffs. Captura telas em 640×360, 800×450 e 1280×720 quando executado com renderer.
- `tests/run_career_tests.gd`: calendário, classificação, simulação dos NPCs, transições e recompensas.
- Suítes de perfil, segurança de save, eventos, missões, progressão e física verificam integrações existentes.

As capturas derivam das telas e dos dados reais do jogo. Medições no PC não comprovam desempenho em Android físico. Nenhum APK ou AAB deve ser produzido sem solicitação explícita.

### Resultado da verificação — 02/10/2026

Inicialização completa e fluxos executados com renderer na cena principal: hub, tabela dos 12 participantes, calendário, ranking, histórico, preparação da mesa, placar por frames, resultado de vitória e derrota e retorno à liga. Foram inspecionadas capturas em 640×360, 800×450 e 1280×720, incluindo campeão, promoção, permanência e rebaixamento. O painel de resultado foi ajustado para caber na largura compacta, manter retratos proporcionais e permitir alcançar a ação de continuar por rolagem.

O teste de integração usa perfil isolado e resultados de frames controlados, emitidos pelos sinais da simulação real. Não representa uma partida inteira jogada manualmente. Os testes também confirmaram restauração após falha de gravação, rejeição de callbacks repetidos, regras antigas de melhor de sete, derrota na semifinal/final sem promoção e avanço assíncrono para uma temporada com novos IDs.

Regressões aprovadas: 36 suítes centrais, carreira, perfil, segurança de save, fluxo de perfil, missões, progressão, eventos, UI e preparação do rack. As últimas execuções de liga e UI não produziram warnings nem erros. O usuário confirmou também execução da liga sem erros/warnings no Debugger do editor aberto. A auditoria anterior recebeu diagnósticos dos 245 scripts sem ocorrências; os quatro scripts modificados na etapa final foram novamente analisados pela sessão existente do editor, com zero diagnósticos.

Logs finais locais: `.tooling/league-delivery-final.log` e `.tooling/league-ui-acceptance.log`. Na confirmação assíncrona medida no PC, a escrita levou 312,49 ms de tempo total, com 17 frames processados durante a espera e maior intervalo de 34,02 ms entre frames. A regressão de montagem do rack mediu mediana de 16,55 ms, p95 de 21,29 ms e máximo de 28,76 ms no mesmo PC. Esses valores não são uma garantia de desempenho no Android.

Uma tentativa adicional de abrir editor separado encontrou falha ao copiar a DLL de hot reload do EOS, usada pelo editor já aberto. Essa instância de verificação foi encerrada; o editor do usuário foi preservado. A tentativa não foi usada como evidência de compilação limpa. A análise final usou o servidor de linguagem da sessão existente e as execuções normais do jogo.

Pendente para aceite em Android físico: medir frame time, memória, touch/mira e IA em aparelho de entrada/intermediário; validar pausa/retomada e persistência ao fechar o processo. Nenhum APK ou AAB foi gerado nesta tarefa. A sincronização entre contas/dispositivos EOS exige uma validação própria e não foi comprovada por estes testes da liga.
