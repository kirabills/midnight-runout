# Save offline

O arquivo principal é `user://midnight_runout_save.json`. A gravação ocorre em `midnight_runout_save.tmp`; o save anterior é copiado para `midnight_runout_save.backup.json` antes da troca. Se o principal estiver ausente, inválido ou ilegível, o backup é tentado e, por fim, valores padrão são usados.

Para preservar o progresso da identidade anterior, o carregamento também tenta `neon_break_save.json` e `neon_break_save.backup.json` tanto na pasta atual quanto na antiga pasta de usuário `Neon Break`. Quando encontra um save legado válido, grava automaticamente uma cópia no novo caminho. No Android, uma build com o novo pacote `com.midnightrunout.pool` é isolada da instalação antiga pelo próprio sistema operacional e não consegue ler os dados privados do pacote anterior.

São persistidos versão, créditos, XP, vitórias, derrotas, bolas encaçapadas, tutorial, tacos e configurações. `CURRENT_VERSION` é a referência para migrações aditivas. Nunca remova uma chave existente sem criar uma etapa de migração.
