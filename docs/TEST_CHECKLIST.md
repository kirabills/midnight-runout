# Checklist de testes

## Automatizado

- [x] Relação entre os três perfis físicos.
- [x] Atribuição de lisas/listradas e manutenção do turno.
- [x] Falta por primeira bola incorreta.
- [x] Derrota por bola 8 antecipada.
- [x] Simulação em passo fixo avança e converge ao repouso.
- [x] Progressão crescente de seis regiões, 60 NPCs e preços de 65 tacos.
- [x] Gesto touch no taco gera força e inicia uma única tacada.
- [x] Gesto de mouse no PC gera força e inicia uma única tacada.
- [x] Os cinco modos especiais carregam formações e placares próprios.
- [x] Smoke test integrado envia o mouse através do HUD e confirma velocidade na bola branca.
- [x] Bola na mão reposiciona a branca por mouse/touch e confirma ao soltar.
- [x] Taco limitado pela borda aceita puxada externa e gesto interno nos cantos.
- [x] Os 60 NPCs possuem conversas, respostas do jogador e revelações de história distintas.
- [x] Atlas premium contém e empacota 35 designs de tacos.
- [x] Taco fora da tela mantém uma alça puxável dentro do viewport.
- [x] Gaveta aceita bolas de objeto e ignora a branca reposicionada.
- [x] Áudio de impacto usa streams procedurais em 44,1 kHz.
- [x] Conversas alternam cinco falas entre rival e jogador.
- [x] Bola 8 e Modo 61 encerram o sorteio no host e no cliente.
- [x] Snapshot online completo permanece abaixo do orçamento interno de 900 bytes.
- [x] Perfil remoto mantém nome, avatar e nível no HUD e no resultado.
- [x] Escolha do modo online acontece antes da criação/entrada em sala.
- [x] Frases rápidas e emojis usam catálogo fechado, touch target móvel e pacote de 13 bytes.
- [x] Revanche online exige confirmação dos dois jogadores e preserva a sala.
- [x] Última bola em 60 × 59 encerra o Modo 61 em 60 × 60 sem remontar a mesa.
- [x] Evento local alterna automaticamente entre futuro, ativo e encerrado.
- [x] Tracking de evento é idempotente por partida e atualiza vitórias, bolas e partidas.
- [x] Recompensas de evento entregam bundle sem duplicar moedas, caixa, taco ou Tokens.
- [x] Moeda de evento permanece separada da carteira normal.
- [x] Dois eventos ativos combinam multiplicadores por regra central (1,25 × 2,0 = 2,5).
- [x] Evento semanal de XP fica inativo às 19:59, ativo de 20:00 a 21:59 e encerra às 22:00 de sábado em Brasília.

## Validação manual necessária em Godot/aparelho

- [ ] Importação sem erros com a versão Godot instalada.
- [ ] Rack sem sobreposição e nenhuma bola atravessa outra em força máxima.
- [ ] Caçapas de canto e meio registram bolas em trajetórias lentas e rápidas.
- [ ] Pinça, arrasto e efeito com dois toques simultâneos.
- [ ] Layout em 16:9, 18:9, 20:9 e tablet, com notch/safe area real.
- [ ] Voltar, pausa, minimizar/retomar e recuperação pelo backup.
- [ ] IA completa uma partida sem travar.
- [ ] PT-BR, inglês e espanhol sem corte de texto.
- [ ] Tela de eventos em Android 16:9, 20:9 e tablet, incluindo scroll e áreas de toque.
- [ ] AAB de produção em Android 8 e Android atual; ARM64.
- [ ] Perfil remoto de FPS, memória, bateria e temperatura por 30 minutos.

## Estado conhecido do preset Android

O teste global exige `gradle_build/export_format=1` e caminho `.aab` no preset
Google Play. Se `export_presets.cfg` estiver temporariamente configurado para
APK, `tests/run_tests.gd` falhará com essa única mensagem mesmo que os testes de
multiplayer passem. Corrigir o preset não significa gerar o pacote; APK/AAB só
deve ser exportado mediante pedido explícito.

## Regressão das configurações

- `tests/run_settings_integration_tests.gd`: inicialização real, seis abas em
  PT-BR/EN/ES, Voltar com descarte de áudio, fontes e contraste, gráficos na
  mesa atual, retomada após Créditos/Cancelar saída, avisos de eventos e uma
  tacada física. Usa armazenamento isolado e mede frame time no host de teste.
- A mesma suíte verifica envio e adoção de preferências com consentimento local
  ligado/desligado, sem alterar o envio de progresso nem o contrato do perfil.
- `run_mobile_layout_regression.gd` e `run_google_session_tests.gd` precisam do
  argumento `-- --profile-google-layout-test` para exibir o controle Google no
  PC. O Android o exibe diretamente.
- Após cada correção, repetir a execução real e conferir Debugger e logs atuais
  com zero erros e zero warnings. Os resultados do PC não comprovam desempenho
  do Android; atualizar o pacote requer solicitação explícita de APK/AAB.

## Bola da Sorte e retorno de bolas

- `run_lucky_ball_tests.gd`: carambolas com o alvo atingido primeiro, manutenção
  da vez para jogador e rival, pontuação somente do alvo, reposição e scratch.
- `run_ball_drawer_tests.gd`: retirada em todas as posições e pelos três dutos,
  devoluções durante a chegada/espera, novas chegadas, ordem preservada e
  canaleta compacta, sem sobreposição. O processamento deve parar ao estabilizar.
- `run_lucky_ball_integration_tests.gd`: cena principal renderizada, roleta,
  retorno real da bola central e tacada física branca → alvo 5 → bola 9 encaçapada.
  Confere reposição, turno, feedback, métricas de missão, canaleta e frame time.
- `run_ai_table_safety_tests.gd`: a IA diferencia carambola com primeiro contato
  no alvo de uma bola errada, preservando os testes de segurança existentes.
