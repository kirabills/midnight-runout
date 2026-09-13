# Roleta Premiada — Godot 4

Sistema completo e modular de roleta recompensada integrado ao **Midnight Runout**. A tela pode ser aberta pelo botão **ROLETA PREMIADA** no menu principal e usa um provedor simulado de anúncios; nenhum SDK externo é necessário nesta etapa.

## Economia e entrega

Os valores monetários ficam em `data/economy_balance.gd`. Com a configuração atual, os prêmios diretos de 25, 50, 100, 150, 300, 750 e jackpot de 2.500 moedas produzem média ponderada de **88,625 moedas por giro** ou **265,875 moedas por anúncio completo**. O efeito Rastro Neon repetido vira 250 moedas, evitando uma recompensa vazia. A caixa especial sorteia e persiste exatamente um power-up antes da animação. Cosmético, caixa e jackpot usam pesos de 0,2%, 0,2% e 0,1% por giro, preservando a raridade na progressão diária.

Moedas, cosméticos e power-ups são entregues aos serviços reais do jogo e registrados por um ID transacional único. A tela **MEU INVENTÁRIO** mostra tacos, mesas, tecidos, bolas, efeitos e consumíveis adquiridos, com identificação dos itens recebidos pela roleta.

## Executar

Abra o `project.godot` do projeto Pool no Godot e pressione **F6/F5**.

```powershell
Godot_v4.7.1-stable_win64.exe --path .
```

Para validar regras e persistência:

```powershell
Godot_v4.7.1-stable_win64.exe --headless --path . --script res://tests/run_roulette_tests.gd
```

## Arquitetura

- `RouletteService`: orquestra anúncio, giro, resultado pendente e coleta.
- `RewardedAdService`: contrato independente do SDK, com estados Loading, Available, Started, Completed, Failed e Cancelled.
- `MockRewardedAdService`: simulador temporário. Apenas `Completed` dispara a tentativa de crédito.
- `DailyLimitService`: aplica 3 giros por anúncio, 16 anúncios/48 giros por dia e carry-over configurável.
- `RewardService`: entrega moedas, cosméticos e caixas à carteira/inventário reais do jogo uma única vez por ID de giro.
- `SaveDataService`: persistência criptografada, MAC de integridade, normalização e histórico de IDs.
- `RouletteConfig`: catálogo central de prêmios, pesos, tipos, ícones e raridades.
- `WheelControl`: animação que recebe um resultado previamente sorteado e para no segmento correspondente.

As listas preservam a posição ao serem reconstruídas depois de comprar, equipar ou resgatar. Em Missões, o offset é preservado durante a atualização incremental; os cabeçalhos de carreira e seus botões **Voltar** ficam fora da área rolável.

## Integrar anúncios reais

Crie `RealRewardedAdService` herdando `RewardedAdService` e implemente `show_rewarded_ad(operation_id)`. Traduza os callbacks do SDK para `_set_state(...)` e emita `completed(operation_id)` **somente** quando o provedor confirmar a recompensa. Depois troque apenas a instância criada em `ui/roulette/roulette_screen.gd`; a roleta e os limites permanecem inalterados.

Em produção competitiva, mova saldo, limite diário, recibos de anúncio e sorteio para um backend autoritativo. Criptografia local reduz adulteração casual, mas nenhum segredo embutido no cliente é inviolável.
