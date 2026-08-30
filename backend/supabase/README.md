# Backend autoritativo de monetização

Este diretório contém a referência segura para validar os produtos consumíveis
da Google Play e resgatar recompensas já confirmadas pelo SSV do AdMob.

## Implantação

1. Aplique `migrations/001_monetization.sql` no projeto Supabase.
2. Configure os segredos somente no ambiente das Edge Functions:
   - `SUPABASE_URL`
   - `SUPABASE_SERVICE_ROLE_KEY`
   - `ANDROID_PACKAGE_NAME=com.AleTecnoApps2.midnightrunout`
   - `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON`
3. Implante `verify-google-play-purchase` e `verify-rewarded-ad`.
4. Configure no Godot `monetization/validation_endpoint` com a URL base das
   funções e `monetization/public_client_key` com a chave **anon/publicável** do
   Supabase. O cliente nunca deve receber a service account nem a service role.

## Garantias

- O catálogo e a quantidade de moedas são definidos novamente no servidor.
- O token da Play é consultado na API Android Publisher e persistido somente
  como SHA-256; a chave primária impede crédito duplicado.
- A recompensa AdMob é consumida por uma função SQL atômica, logo duas
  requisições concorrentes não podem resgatar o mesmo evento.
- Falha de rede, resposta incompleta ou servidor não configurado bloqueiam a
  entrega; não existe concessão local de contingência.

## SSV do AdMob

`verify-rewarded-ad` não substitui o receptor público do callback SSV. Antes de
ativar `monetization/reward_ssv_enabled`, implemente um endpoint que valide a
assinatura ECDSA do callback do Google, confirme `custom_data`/perfil e grave o
`event_id` em `admob_reward_grants`. Até isso existir, o projeto mantém anúncios
recompensados desativados por padrão.
