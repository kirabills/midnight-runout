# Save offline

O arquivo principal é `user://midnight_runout_save.json`. A gravação ocorre em `midnight_runout_save.tmp`; o save anterior é copiado para `midnight_runout_save.backup.json` antes da troca. Se o principal estiver ausente, inválido ou ilegível, o backup é tentado e, por fim, valores padrão são usados.

Para preservar o progresso da identidade anterior, o carregamento também tenta `neon_break_save.json` e `neon_break_save.backup.json` tanto na pasta atual quanto na antiga pasta de usuário `Neon Break`. Quando encontra um save legado válido, grava automaticamente uma cópia no novo caminho. No Android, uma build com o novo pacote `com.midnightrunout.pool` é isolada da instalação antiga pelo próprio sistema operacional e não consegue ler os dados privados do pacote anterior.

São persistidos versão, créditos, progressão geral, vitórias, derrotas, bolas encaçapadas, tutorial, tacos e configurações. `CURRENT_VERSION` é a referência para migrações aditivas. Nunca remova uma chave existente sem criar uma etapa de migração.

## Progressão geral

O bloco `progression` armazena nível, XP dentro do nível, XP total, excedente no nível máximo, histórico recente, eventos já processados e recompensas recebidas. A chave histórica `xp` continua sendo gravada como espelho do XP total para compatibilidade.

Saves sem `progression` têm o XP acumulado convertido pela curva atual, sem perder excedente. Moedas continuam na carteira global e cosméticos continuam no inventário de `CosmeticManager`; recompensas de nível apenas concedem itens nesses sistemas existentes. Liga, ranking e torneios permanecem estados independentes.

O estado `career` da Liga está na versão 6. A normalização aceita o estado competitivo moderno anterior sem reconstruir a temporada e acrescenta o registro idempotente de recompensas sazonais. Divisão, rodada, classificação, calendário, resultados, histórico, promoções, rebaixamentos e títulos continuam no mesmo save global. Recompensas usam a carteira e o inventário cosmético existentes.
