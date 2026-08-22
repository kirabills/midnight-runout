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

## Validação manual necessária em Godot/aparelho

- [ ] Importação sem erros com a versão Godot instalada.
- [ ] Rack sem sobreposição e nenhuma bola atravessa outra em força máxima.
- [ ] Caçapas de canto e meio registram bolas em trajetórias lentas e rápidas.
- [ ] Pinça, arrasto e efeito com dois toques simultâneos.
- [ ] Layout em 16:9, 18:9, 20:9 e tablet, com notch/safe area real.
- [ ] Voltar, pausa, minimizar/retomar e recuperação pelo backup.
- [ ] IA completa uma partida sem travar.
- [ ] PT-BR, inglês e espanhol sem corte de texto.
- [ ] APK em Android 8 e Android atual; ARMv7 e ARM64.
- [ ] Perfil remoto de FPS, memória, bateria e temperatura por 30 minutos.
