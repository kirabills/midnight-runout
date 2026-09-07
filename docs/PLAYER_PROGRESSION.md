# Progressão geral do jogador

O nível representa experiência acumulada e não determina Liga, ranking, dificuldade, física ou atributos do taco. Liga e Torneio mantêm seus próprios estados competitivos.

## Arquitetura

- `data/player_progression_config.gd`: curva, nível máximo, valores por atividade, limites anti-exploit e trilha de recompensas.
- `autoload/progression_manager.gd`: valida eventos concluídos, concede XP, processa múltiplos níveis, entrega recompensas e mantém histórico limitado.
- `autoload/save_service.gd`: persiste os blocos `progression` e `player_profile` no save existente. A chave legada `xp` espelha o XP total.
- `autoload/cosmetic_manager.gd`: recebe diretamente os cosméticos desbloqueados; não existe inventário paralelo.
- `ui/app.gd`: apresenta chip no menu, HUD compacto, tela de Progressão e feedback animado no resultado.

## Curva

O XP para sair de um nível é calculado por:

`BASE_XP + LINEAR_GROWTH × índice + CURVE_GROWTH × índice ^ CURVE_POWER`

Todos os parâmetros ficam centralizados. A curva mais longa começa em 150, 194, 246 e 302 XP; no nível 50, a próxima meta é 4.507 XP, e no nível 199 é 26.188 XP. O limite atual é 200, configurável em `MAX_LEVEL`; no máximo, novos ganhos vão para `overflow_xp` sem overflow numérico.

Saves da curva anterior preservam o nível e a proporção de progresso dentro dele. Quem já estava no antigo nível máximo 100 continua dali e pode avançar até 200 usando também o XP excedente acumulado.

## Regras de concessão

Partidas rápidas, História, Ligas, Torneios e modos especiais possuem tabelas centrais próprias. Uma vitória rápida comum concede aproximadamente 60–76 XP antes da sequência; modos mais longos pagam um pouco mais. Vitória, bolas encaçapadas, sequência limitada, mesa limpa, avanço de torneio, promoção e títulos podem compor o prêmio, mas todos esses bônus foram reduzidos para acompanhar a curva até o nível 200. Na derrota, o total inteiro do evento é limitado a 10–15 XP conforme a atividade; mesa limpa, promoção e títulos nunca são concedidos ao perdedor. Simulação de Liga, prática livre, partidas incompletas e sessões online não concedem XP.

Cada conclusão recebe um ID. IDs já processados não concedem XP novamente. Bônus por bolas e sequência têm limites, e o histórico mantém somente as 20 entradas mais recentes.

O jogador pode definir um nome de até 18 caracteres e escolher um avatar predefinido na tela de Progressão. O perfil é global, salvo offline e sincroniza o nome do competidor humano na Liga existente.

## Recompensas

As recompensas configuradas são moedas, cosméticos visuais, títulos e badges. A trilha agora inclui marcos adicionais nos níveis 125, 150, 175 e 200. Nenhuma recompensa libera atributos competitivos. Novos tipos visuais podem ser adicionados à configuração e às coleções persistidas sem alterar a curva ou a Liga.
