# Perfil de jogador offline-first e EOS

## Compatibilidade verificada

O projeto contém `Epic Online Services Godot (EOSG) 2.3.0`, baseado no EOS SDK
`1.19.1.2`. A distribuição instalada expõe `PlayerDataStorage` pela API de baixo
nível e contém binários para Windows x64 e Android ARM64/x86_64. O preset Android
do jogo usa Gradle e ARM64, inicializa `EOSSDK` em `GodotApp`, e habilita somente
`INTERNET`, `ACCESS_NETWORK_STATE` e `ACCESS_WIFI_STATE` para o EOS.

O adapter usa exatamente os callbacks expostos por essa versão:

- `playerdatastorage_interface_query_file_callback`;
- `playerdatastorage_interface_read_file_data_callback` e
  `playerdatastorage_interface_read_file_callback`;
- `playerdatastorage_interface_write_file_callback`;
- `playerdatastorage_interface_delete_file_callback`.

Cada chamada recebe um `client_data` exclusivo. Assim, chunks e conclusões de
operações antigas não são confundidos. O adapter permite somente uma operação
nativa crítica por vez, inclusive quando a espera expira antes do callback final.

## Arquitetura

- `PlayerProfile`: schema, migração, normalização e validação independente de
  plataforma.
- `PlayerProfileManager`: autoload de coordenação; mantém dirty flag, autosave,
  eventos de ciclo de vida e sincronização assíncrona.
- `LocalProfileSaveService`: gravação em `user://profile`, verificação do JSON,
  backup e restauração.
- `AtomicSaveFile`: escrita temporária, integridade SHA-256, backup validado e
  substituição sem remover antecipadamente o principal.
- `EOSSaveRequestWaiter`: timeout, identificação da requisição, conclusão adiada
  para fora da pilha nativa e cancelamento no shutdown.
- `ProfilePlatformService`: gera um UUID de instalação sem hardware ID.
- `ProfileTransactionQueue`: persiste operações idempotentes e só as remove
  depois da confirmação do upload.
- `EOSCloudSaveService`: fronteira única com EOS Player Data Storage.
- `ProfileSyncManager`: decide upload, download, merge ou conflito usando
  revisões e o último estado comum.
- `ProfileConflictResolver`: une somente configurações e IDs desbloqueados
  quando os blocos sensíveis são iguais. Economia, progressão, estatísticas,
  eventos e quantidades divergentes geram `SYNC_CONFLICT`.

`SaveService` permanece como fachada compatível para os sistemas existentes.
Cada gravação válida atualiza o perfil central, que contém também `game_state`
para preservar sem perda carreira, história, missões, torneios, desafios,
cosméticos e configurações já implementados.
O booleano de gravação reflete esse commit central quando o perfil está ativo.
Falha somente do espelho legado é registrada como pendência, sem desfazer uma
recompensa já persistida; a gravação seguinte refaz o espelho.

## Arquivos locais

```text
user://profile/
  player_profile.json
  player_profile.backup.json
  player_profile.tmp
  pending_operations.json
  save_metadata.json
  eos_persistent_auth.marker
  conflicts/<id>-local.json
  conflicts/<id>-cloud.json
```

A escrita verifica o schema em memória e os bytes após flush/close. Somente um
principal válido pode substituir o backup. Na abertura, um temporário completo
com revision maior pode ser recuperado; principal inválido tenta o backup.
Saves anteriores sem checksum continuam aceitos. Novas gravações incluem
`_integrity_format=json-bytes-v1` e `_integrity_sha256`, sem alterar o schema do
perfil. Formatos anteriores com checksum canônico também continuam legíveis.

## Identidade e login

Depois do splash, o primeiro início abre a escolha **Conectar conta Epic** ou
**Entrar como convidado**. A escolha é persistida em `save_metadata.json` e a
tela deixa de aparecer nos inícios seguintes. Cancelar ou falhar o Account Portal
não bloqueia o jogo: a opção convidada permanece disponível. A mesma conexão
também pode ser feita depois pela tela de Perfil.

O modo convidado usa EOS Connect Device ID quando o serviço está disponível e
continua totalmente local quando ele não está. Essa identidade é específica da
instalação e não promete continuidade entre aparelhos. Depois do primeiro
Account Portal bem-sucedido, um marcador local habilita Persistent Auth nos
próximos inícios. Falhas de autenticação preservam todo o save.

Ao conectar explicitamente uma conta depois de jogar como convidado, um save já
existente nessa conta tem prioridade e é baixado mesmo que a revisão local do
convidado seja numericamente maior. Antes da troca, o perfil convidado é gravado
em `profile/conflicts` e suas operações pendentes são isoladas para não serem
reaplicadas sobre a conta. Se a conta ainda não possui save remoto, o progresso
local é mantido e enviado como o primeiro save da conta.

Continuidade Windows/Android exige que o jogador conecte a mesma conta Epic nos
dois aparelhos. O `installation_id` nunca substitui o Product User ID do EOS.

## Cloud Save e configuração necessária

O arquivo remoto é `midnight_runout_profile.json` em EOS Player Data Storage.

## Login Google no Android

O Google usa a identidade de produto e o arquivo remoto do EOS associados ao
PUID ao qual essa conta Google foi vinculada. A ponte nativa em
`native/google_identity_android` obtem um Google ID Token pelo Android
Credential Manager; `GoogleIdentityProvider` o entrega ao EOS Connect como
`GoogleIdToken`. No primeiro vínculo, uma conta Google nova é ligada ao PUID do
Device ID. Se a conta Google já possui outro PUID, o fluxo usa
`Connect.TransferDeviceIdAccount`, preserva o PUID Google e transfere o Device
ID da instalação para ele. Assim, as próximas aberturas autenticam o mesmo PUID
diretamente pelo Device ID e não precisam consultar o Google novamente.

A abertura, retomada e navegação não chamam o Credential Manager. Seleção
automática e `setPreferImmediatelyAvailableCredentials(true)` não garantem
ausência de interface; portanto, a restauração usa exclusivamente o Device ID
do EOS. A escolha da conta e seu PUID são persistidos nos metadados locais,
independentemente de perfis baixados de outra plataforma. A tela acompanha os
eventos de identidade e mostra a conta conectada assim que a restauração termina.
Se uma instalação antiga ainda aponta para o convidado, ela mantém o perfil
Google local e bloqueia sincronização com o PUID errado; o botão explícito de
login permite reparar o vínculo uma vez. O seletor só é aberto por esse botão.

O Play Games Services v2 não substitui esse fluxo. A autenticação de plataforma
do Play Games pode ocorrer automaticamente, mas o Player ID do Play Games não
deve ser usado como identidade primária do jogo, chave de inventário ou chave
de cloud save. Para recuperar no Android um save criado apenas com uma conta
Epic no PC, o jogador deve entrar com a mesma conta Epic; usar somente um Google
ainda não vinculado cria outra identidade de produto e, portanto, outro save
remoto.

Configure o OAuth Web Client ID por `GOOGLE_WEB_CLIENT_ID`, pela chave
`google/auth/web_client_id` ou em `google_credentials.local.cfg` (ignorado pelo
Git):

```ini
[google]
web_client_id="SEU_CLIENT_ID.apps.googleusercontent.com"
```

O pacote Android e `com.AleTecnoApps2.midnightrunout`. Cadastre no Google Auth
Platform as impressoes SHA-1 de desenvolvimento e producao. Nunca use e-mail ou
o Player ID do Google como chave do save; a chave continua sendo o PUID do EOS.
Para habilitar uploads, configure uma chave de criptografia EOS com exatamente
64 caracteres hexadecimais por `EOS_ENCRYPTION_KEY` ou por
`tools/provision_eos_credentials.ps1`. Sem essa chave, o adapter fica
indisponível e o jogo opera offline; ele não tenta um upload que o SDK rejeitaria.

No portal EOS, a política do cliente deve permitir apenas as ações necessárias
de Connect/Auth e Player Data Storage para o usuário autenticado. Account Portal
no Android também exige `EOS_CLIENT_ID` no processo de build para gerar o scheme
de retorno. No Windows, o executável distribuído precisa do bootstrapper exigido
pelo EOS SDK para Account Portal.

### Checklist para habilitar em produção

1. No Epic Developer Portal, mantenha o Product, Sandbox e Deployment iguais aos
   valores públicos da seção `[eos]` de `project.godot`.
2. Crie ou selecione um Client e configure sua Client Policy com as permissões
   mínimas de Auth, Connect e Player Data Storage (consultar, ler, gravar e
   apagar o arquivo do próprio usuário).
3. Guarde o Client Secret fora do Git e defina `EOS_CLIENT_SECRET` localmente e
   no cofre de secrets do ambiente de build.
4. Crie uma chave aleatória de **exatamente 64 caracteres hexadecimais** uma única vez,
   guarde-a junto dos secrets e use o mesmo `EOS_ENCRYPTION_KEY` no Windows e no
   Android. Trocar essa chave torna saves cloud anteriores ilegíveis.
5. Provisione o arquivo local ignorado pelo Git:

   ```powershell
   $env:EOS_CLIENT_SECRET = "seu-client-secret"
   $bytes = [byte[]]::new(32)
   $rng = [Security.Cryptography.RandomNumberGenerator]::Create()
   $rng.GetBytes($bytes)
   $rng.Dispose()
   $env:EOS_ENCRYPTION_KEY = -join ($bytes | ForEach-Object { $_.ToString("x2") })
   .\tools\provision_eos_credentials.ps1
   ```

6. Para um build Android que use Account Portal, defina também
   `EOS_CLIENT_ID` no mesmo processo que executará o Gradle. O template gera o
   callback `eos.<client-id>://auth` no manifesto.
7. Distribua o bootstrapper/crossplay redistributable exigido pelo EOS ao testar
   Account Portal no Windows.
8. Teste com duas instalações usando a mesma conta: grave no aparelho A, feche,
   abra o aparelho B e confirme download; depois faça o caminho inverso e valide
   que não houve duplicação de moedas/recompensas.

O projeto já possui Product ID, Sandbox ID, Deployment ID e Client ID. Enquanto
o arquivo local tiver apenas o Client Secret, login e convidado podem funcionar,
mas o Cloud Save continuará deliberadamente desabilitado até receber a chave de
64 caracteres hexadecimais.

## Sincronização e conflitos

`revision` é a fonte principal de ordenação. `last_modified` é somente
informativo. `save_metadata.json` mantém as revisões local, cloud e comum que
foram confirmadas.

- Cloud ausente: upload inicial.
- Local limpo e cloud avançado: download.
- Cloud inalterado e local avançado: upload.
- Ambos avançados: merge seguro ou `SYNC_CONFLICT`.

Cloud com revision menor nunca é adotado automaticamente na mesma identidade.
Uma troca explícita para outra conta mantém o fluxo de restauração de conta e
guarda uma cópia do convidado. Suas operações são isoladas no próprio perfil
local antes de remover a fila, impedindo replay incorreto após um crash entre
as duas gravações. IDs de operações ainda pendentes não são limitados a 512;
esse limite vale somente para o histórico já confirmado.

O estado local é consultado novamente depois das esperas de rede. Um upload da
revision 153 confirma somente essa revision; se o gameplay produziu 154, ela
permanece ativa e pendente. Metadados incluem fingerprints do último estado
confirmado para distinguir revisões numericamente iguais com conteúdo diferente.

Um conflito grava as duas cópias antes de emitir o sinal. A API permite resolver
explicitamente escolhendo a cópia local ou a cloud; nenhuma das duas é apagada
automaticamente. Moedas e premium currency nunca usam `max()`, inventário com
quantidade não usa maior valor e recompensas não são reaplicadas apenas porque
outro aparelho conectou.

## Android e desempenho

Não há polling de sincronização por frame nem serialização em `_process()`.
O EOS mantém budget de 1 ms por tick; autosave ocorre a cada 20 segundos somente
com dirty flag. Erros recuperáveis usam timer único com intervalos de 2, 5, 10,
30 e 60 segundos, permanecendo em 60 enquanto houver pendências. Erros permanentes
e conflitos interrompem o retry automático. Pausa impede novas operações;
retorno solicita sincronização. A gravação local continua síncrona e seu custo
precisa ser medido no aparelho, especialmente em perfis grandes.

Autenticação exige Connect realmente autenticado, além do SDK inicializado.
Login persistente que falha preserva a conta local e fica offline. Callbacks de
autenticação sem identificador que expiram bloqueiam novas autenticações até
reiniciar, para não consumir uma resposta antiga em outra tentativa. O shutdown
interrompe HAuth, as esperas, o processamento e as entradas do mediador P2P antes
de liberar a plataforma; essa liberação fica fora da pilha de callback do EOS.

Evidências, limitações e roteiro Android: [auditoria de save/EOS](SAVE_SYNC_AUDIT.md).

Cloud Save não é anti-cheat. Compras, premium currency, ranking competitivo e
recompensas administrativas continuam marcados para autoridade futura de
servidor.

### Correção nativa de estabilidade do PlayerDataStorage

O wrapper EOSG 2.3.0 original passava um `RefCounted*` do Godot diretamente em
`ClientData` e o referenciava/liberava manualmente entre callbacks assíncronos.
Em Android isso produziu tombstones em `RefCounted::init_ref` durante leitura e
gravação, porque um callback podia reconstruir um `Ref` a partir de um ponteiro
já inválido. Os binários ARM64 incluídos usam o patch reproduzível em
`native/eosg_android_player_data_storage_lifetime.patch`: cada operação mantém
um contexto C++ próprio até o callback final, sem ponteiro cru para objeto
Godot. A gravação também limita cada cópia ao buffer informado por
`DataBufferLengthBytes`, impedindo overflow quando o SDK oferece um buffer menor
que o chunk solicitado. O callback opcional de progresso permanece desativado,
pois o serviço de save não o consome.

### Referência confirmada e mudanças já incluídas na nuvem

`last_synced_profile.json` preserva uma referência atômica da última confirmação.
Instalações antigas podem recuperar a referência de um backup validado com a
revisão confirmada. A inicialização captura essa referência antes de emitir
notificações que possam substituir o backup. Com revisão remota maior e histórico
transacional descendente, `ProfileSyncAncestry` permite baixar quando todas as
mudanças locais já aparecem no remoto; histórico de missões é comparado por
período e por conclusões. Mudanças exclusivas continuam gerando conflito.
Atualizar o horário de último login durante um request não caracteriza mudança
de progresso. A escolha Epic persistida também permite restaurar a sessão em
instalações antigas sem o arquivo marcador.

### Preferências opcionais na nuvem

`ProfileSettingsPolicy` separa as preferências do progresso. A opção
`cloud_settings_enabled` pertence à instalação e nunca é habilitada por um
perfil remoto. Desligada, mantém configurações locais ao baixar progresso e
preserva preferências já compartilhadas por outro aparelho ao enviar progresso.
O primeiro envio sem consentimento mantém a seção obrigatória `settings` vazia
e omite `game_state.settings`. Ligada, permite enviar e receber preferências.

`ProfileSyncManager` aplica essa política em sincronização normal, restauração
de conta e resolução explícita de conflito. A comparação ignora preferências
quando a opção está desligada, evitando reenvios causados apenas por diferenças
locais. `runtime_profile_applied` encaminha as preferências adotadas ao fluxo de
UI, áudio e gráficos da partida atual.
