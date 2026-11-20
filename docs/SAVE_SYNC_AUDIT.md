# Auditoria e correção de save local / EOS

Data: 01/10/2026. Checkout autorizado: `C:\Users\Alexandre-PC\Documents\pool`,
branch `codex/app-bootstrap-refactor`, base `5a902fc`.

**Estado: alterações implementadas e verificadas no Windows; aceite final ainda
pendente de conferência visual do Debugger e validação do código atual no Android.**
Nenhum APK/AAB foi produzido. Alterações que já existiam em física, animação,
orientação mobile, `project.godot`, `ui/app.gd` e seus testes foram preservadas.

## Divergência PC / Android verificada no save real

Na verificação adicional de 01/10/2026, o PC tinha revisão 155 e 568.924 moedas;
o Android conectado por adb tinha revisão 158 e 569.506 moedas. Ambos usavam
a mesma identidade EOS e o nome Kirabills. A leitura real de Player Data Storage
confirmou a revisão 158 e o saldo do Android, sem upload.

Foram reproduzidos três bloqueios:

- A instalação antiga do PC guardava `auth_mode=EPIC`, mas não o marcador de
  autenticação. A inicialização escolhia Device ID. Agora também consulta a
  escolha Epic validada e tenta restaurar a credencial persistente do SDK.
- A revisão 155 apenas renovava as missões diárias. A nuvem já continha essa
  renovação e conclusões adicionais do Android, mas a comparação exigia que
  toda mudança local tivesse a mesma revisão da última confirmação.
- Na execução real, um callback atualizava `identity.last_login` durante o
  download. A comparação tratava esse horário de sessão como progresso novo
  e bloqueava a adoção mesmo sem mudanças de carteira ou gameplay.

`ProfileSyncAncestry` compara o estado local e remoto com a última confirmação.
Só permite esse caminho quando a revisão remota é maior, o histórico transacional
remoto estende o local e todas as alterações locais já estão incluídas no remoto.
O histórico de missões é comparado por período e por conclusões, preservando
conclusões exclusivas do PC. Edição local de nome, campanha ou saldo ainda exige
escolha. `last_login` é excluído apenas da verificação de mudanças durante a
espera; revisões, identidade EOS, transações e gameplay continuam verificados.

O perfil confirmado fica em `last_synced_profile.json`, protegido pelo writer
atômico. Na migração, um backup validado com a revisão confirmada pode fornecer
essa base. Ela é capturada antes da normalização/notificações de inicialização,
que podem gravar e substituir o backup anterior. Uma cópia validada da revisão
154, conservada na reprodução isolada antes desse overwrite, recuperou a base
da instalação atual; essa recuperação não alterou seu saldo nem o perfil ativo.
A tela Perfil também é atualizada por evento após uma adoção, incluindo nome,
avatar, estatísticas e histórico; não há atualização por frame.

**Resultado real:** o PC baixou revisão 158 com 569.506 moedas. Depois de fechar
o processo e iniciar novamente, retornou `IN_SYNC`, mantendo esse saldo. A leitura
dos arquivos PC/Android confirmou nome, carteira, nível 12, XP 94 e identidade
iguais. A captura `.tooling/coin-divergence-profile-final.png` mostra esse saldo
no renderer real do jogo. Nenhum perfil de produção foi enviado à nuvem.

Evidências adicionais:

- `.tooling/coin-divergence-main-observe-final.log`: adoção real da revisão 158.
- `.tooling/coin-divergence-main-restart-final.log`: nova inicialização, `IN_SYNC`
  e conferência do nome na tela Perfil.
- `.tooling/coin-divergence-safety-final.log`: rotação já incluída, preservação
  de alterações exclusivas, ausência de base e callback de login durante leitura.
- `.tooling/coin-divergence-flow-clean.log`: cena principal em janela e mudança
  do nome/saldo com Perfil aberto, além das duas escolhas de conflito.
- `.tooling/coin-divergence-core-final.log`: 36 suítes aprovadas.
- `.tooling/coin-divergence-auth-shutdown-final.log`: shutdown durante login.
- `.tooling/coin-divergence-diagnostics-final.log`: 240 scripts, 240 respostas,
  zero diagnósticos, em cópia de validação fora da pasta do projeto para evitar
  a DLL bloqueada pelo editor aberto. Uma inferência de retorno de login que
  falhava na importação nova recebeu tipo `bool` explícito.

Os logs dessas execuções finais não contêm warnings nem erros do Godot. O helper
de inspeção visual do Debugger continua indisponível; seu kernel falhou novamente
mesmo após reset. Não se afirma que o painel foi conferido. O aparelho Android
foi usado somente para ler a instalação existente; os testes Android do código
adicional e os critérios de desempenho continuam pendentes. A persistência da
base adiciona trabalho somente na confirmação da sincronização, e seu custo no
aparelho ainda precisa ser medido. Nenhum APK/AAB foi gerado nesta correção.

A sessão anterior do editor de validação também registrou um aviso de
serialização `NaN` durante a consulta ampla do LSP, sem diagnóstico associado
nos scripts consultados. Sua origem não foi atribuída ao projeto ou a terceiros
sem prova e permanece separada dos logs do jogo. Uma tentativa de encerramento
por `--quit-after 20` interrompeu o scanner do editor (`Scan thread aborted`,
`editor_file_system.cpp:1757`); a importação final usa `--import`, que aguarda
o término desse trabalho.

## Causas encontradas e correções

| Evidência no fluxo anterior | Correção |
| --- | --- |
| O upload guardava um snapshot e, ao terminar, podia gravá-lo sobre o perfil produzido durante a espera. | Snapshot enviado é imutável; o estado ativo é consultado após a espera. Confirmar 153 mantém 154 ativa e com `cloud_dirty=true`. |
| Histórico de transações remoto podia autorizar adoção mesmo com revision menor. | Histórico auxilia a comparação, mas não autoriza rollback automático na mesma identidade. Divergência real pede escolha. |
| Download e restauração de conta podiam decidir usando o perfil do início da operação. | Releitura após o await; mudança durante download impede a restauração automática e exige nova comparação. |
| Comparação sensível cobria resumos canônicos, mas ignorava parte de carreira, campanha, missões e consumíveis em `game_state`. | Esses blocos entram na detecção de conflito. |
| A fachada legada era gravada antes do perfil central; um crash entre as gravações criava duas versões incompatíveis. | Perfil central é persistido antes do espelho legado; falha central é propagada. |
| Falha no espelho depois do commit central podia retornar `false` e fazer o chamador desfazer uma recompensa já durável. | O retorno confirma a fonte ativa: falha central continua falha; falha somente do espelho registra pendência e preserva a recompensa. O espelho é refeito na gravação seguinte. |
| Depois de falha central e rollback do chamador, autosave podia gravar o snapshot da tentativa que falhou. | Autosave recaptura `SaveService.data`; teste de rollback confirma que não ressuscita a recompensa desfeita. |
| Backup podia receber o principal corrompido; o principal era removido antes do rename. Metadados e fila não tinham a mesma proteção. | Writer comum com temp, flush/close, verificação dos bytes, integridade, backup somente de principal válido e rename sem remoção antecipada. |
| O parser aceitava revision string/fracionária, schema futuro e containers que causariam falhas posteriores. | Validação de revision, save_version, seções, carteira/progressão, identidade e tipos dos campos consumidos pelo perfil e pelas preferências, incluindo IDs nas listas de tacos, cosméticos e transações. Payload limitado a 4 MiB. |
| `force_upload` e adoção explícita podiam concorrer com sincronização normal. | Todas as resoluções usam o mesmo bloqueio da sincronização; o adapter também serializa operações nativas. |
| Timeout podia liberar o bloqueio enquanto a operação do SDK ainda existia. | Options/handles continuam retidos até o callback final; o gate permanece fechado. Callback antigo não conclui a espera de outro request. |
| Conclusões retomavam GDScript dentro da pilha nativa do EOS. | Conclusão adiada; resultados ainda pendentes não são tratados como confirmação final. |
| Um teste real reproduziu HAuth retomando login durante `EOS_Platform_Release`, acessando Auth depois de a interface ter sido zerada. | HAuth recebe shutdown antes da liberação; esperas têm timeout/cancelamento e verificam encerramento antes de continuar. |
| O mesmo teste reproduziu registro de notificações P2P por um Connect tardio durante release. O código nativo zera as interfaces antes de entregar os callbacks finais. | Desconectar as entradas específicas de login/processamento do `EOSGPacketPeerMediator` antes de liberar EOS. Não houve alteração de binários. |
| Strings de identidade em cache eram usadas como sinal de autenticação. | Disponibilidade exige plataforma viva e Connect com `LoggedIn`; identidade persistida Google/Epic deve coincidir com a ativa. Falha de conta persistida mantém o perfil offline. |
| Operações de convidado eram removidas antes de adotar duravelmente o perfil da conta. | Adoção grava um journal local de IDs isolados antes de confirmar a fila; após crash não reaplica recompensas convidadas na conta. |
| Erro depois de gravar o perfil, mas antes de confirmar fila/metadados, podia manter um perfil diferente em memória. | Resultado informa `local_committed`; o coordenador mantém o perfil efetivamente gravado mesmo quando a sincronização termina com erro. |
| O limite de 512 IDs também removia IDs de transações ainda pendentes. | Pendências conservam todos os IDs; somente o histórico confirmado é limitado. Reinício simulado com 620 operações não duplica saldo. |
| Falhas offline podiam repetir o primeiro intervalo; suspensão/desconexão do SDK não estavam classificadas como recuperáveis. | Backoff 2/5/10/30/60 s, sondagens a cada 60 s somente para pendências recuperáveis; erros permanentes e conflitos param o retry. |

As capturas do usuário mostraram cinco `await` desnecessários e uma variável
sem uso introduzidos durante esta alteração. Os seis foram corrigidos. A análise
ampliada também encontrou e corrigiu warnings antigos em `check_save.gd`,
`ServerEventTimeProvider` e no teste de missões, sem supressões nem mudança da
severidade de warnings.

O patch nativo de Player Data Storage já estava neste checkout antes da auditoria:
`native/eosg_android_player_data_storage_lifetime.patch`. A documentação anterior
relaciona `RefCounted::init_ref` a `ClientData` cru e descreve correção de retenção
do contexto e limite do buffer. Isso é evidência histórica; não foi obtido um
tombstone Android novo que comprove que todos os crashes atuais têm essa causa.
Os dois caminhos de shutdown acima foram reproduzidos e corrigidos nesta sessão.

## Fluxo final

1. `SaveService` carrega um save legado validado ou seus backups.
2. `PlayerProfileManager` recupera o perfil central: temp completo mais novo,
   principal válido ou backup. Normaliza formatos existentes e reaplica apenas
   operações que ainda não foram aplicadas nem isoladas.
3. O gameplay usa os dados locais. Mudança relevante incrementa revision,
   persiste o perfil central e marca a nuvem pendente; depois grava o espelho legado.
4. EOS inicializa e autentica em paralelo ao jogo. SDK criado não significa
   identidade autenticada. Falha de conta deixa progresso local disponível.
5. O serviço persistente consulta/lê o arquivo em buffer temporário. Só `NotFound`
   representa ausência; falha de transporte/autenticação não representa save vazio.
6. Validar tamanho, chunks, JSON, formato, schema e integridade antes da decisão.
   Saves antigos sem checksum continuam legíveis; o schema do perfil permanece 1.
7. Comparar revision, fingerprints confirmados, histórico e perfil atual após a
   espera. Não usar horário do aparelho como autoridade de ordenação.
8. Upload envia uma revision determinada. Somente callback final de sucesso
   confirma os IDs incluídos e grava as revisões/fingerprints confirmados.
9. Progresso produzido durante upload permanece ativo e pendente. Conflito guarda
   cópias e oferece as escolhas reais na tela Perfil: aparelho, nuvem ou depois.

Estados do coordenador: `IDLE`, `DOWNLOADING`, `UPLOADING`,
`RESOLVING_CONFLICT`. Autenticação pertence ao `EOSManager`; espera de retry
pertence ao timer único de `PlayerProfileManager`. Não há polling de sync por frame.

Revisões só são comparáveis dentro da mesma identidade/história. Na troca
explicitamente solicitada para outra conta, preservar o fluxo existente de
restauração é necessário: a revisão do convidado não ordena a revisão dessa conta.
A cópia local e o journal de isolamento protegem essa transição.

## Arquivos desta alteração

| Grupo | Arquivos |
| --- | --- |
| Persistência | `systems/player_profile/atomic_save_file.gd` (novo), `local_save_service.gd`, `transaction_queue.gd`, `autoload/save_service.gd` |
| Perfil/decisão | `systems/player_profile/player_profile.gd`, `profile_sync_manager.gd`, `profile_conflict_resolver.gd`, `profile_settings_policy.gd`, `autoload/player_profile_manager.gd` |
| EOS/lifecycle | `systems/player_profile/eos_save_request_waiter.gd` (novo), `eos_cloud_save_service.gd`, `autoload/eos_manager.gd`, `addons/epic-online-services-godot/heos/hauth.gd` |
| UI | `ui/premium/profile_sync_conflict_dialog.gd` (novo), `profile_screen.gd` |
| Testes | `tests/run_save_sync_safety_tests.gd`, `run_save_sync_flow_tests.gd`, `run_eos_auth_shutdown_tests.gd`, `run_eos_cloud_read_tests.gd` (novos); `run_player_profile_tests.gd`, `run_player_profile_flow_tests.gd` |
| Warnings antigos | `check_save.gd`, `systems/events/time/server_time_provider.gd`, `tests/run_mission_tests.gd` |
| Documentação | `docs/PLAYER_PROFILE_EOS.md`, este relatório |

Scripts novos têm seus `.gd.uid`. O diff preexistente de `ui/app.gd` não recebeu
implementação desta tarefa; UI de conflito e regras permanecem em módulos próprios.

## Execuções e cobertura

Godot utilizado: `4.7.1.stable.official.a13da4feb`, console Windows. Saves de
testes usam diretórios isolados. A leitura com EOS real não publicou perfil nem
alterou o save ativo; uploads foram testados com transporte controlado.

| Execução | Resultado / evidência local |
| --- | --- |
| Suíte geral | `PASS (36 suites)`, `.tooling/save-audit-core-final.log` |
| Perfil e decisões | `PLAYER_PROFILE_TESTS_OK`, `.tooling/save-audit-profile-unit-final.log` |
| Missões e eventos | `MISSION_SYSTEM_TESTS: 0 failures` / `EVENT SYSTEM TESTS: PASS`, `.tooling/save-audit-mission-final.log` e `.tooling/save-audit-events-final.log` |
| Inicialização/adoção pela cena principal | `PLAYER_PROFILE_FLOW_TESTS_OK`, `.tooling/save-audit-player-flow-final.log` |
| Falhas, races, integridade, recuperação e 620 operações | `SAVE_SYNC_SAFETY_TESTS_OK`, `.tooling/save-audit-safety-final.log` |
| Janela real da cena principal, conflito local/nuvem e navegação | `SAVE_SYNC_FLOW_TESTS_OK`, `.tooling/save-audit-visible-flow-final.log`; captura `.tooling/save-sync-conflict.png` em 800×360 |
| EOS real encerrando durante login | `EOS_AUTH_SHUTDOWN_TESTS_OK`, `.tooling/save-audit-auth-shutdown-final.log` |
| EOS Player Data Storage real, somente leitura | `EOS_CLOUD_READ_TESTS_OK exists=true`, `.tooling/save-audit-eos-read-final.log` |
| Análise estática pelo Language Server do Godot | `.tooling/save-audit-script-diagnostics-final.log`; 239 scripts do projeto e HAuth alterado, com resposta individual |

A execução com janela parte de um processo de jogo fechado, atravessa a
inicialização real e aciona os botões da própria UI. Foi inspecionada sua captura;
mensagem, revisões, animação, escolhas e áreas touch usam o renderer do projeto.
Não foram usados previews genéricos nem assets novos.

| Caso solicitado | Verificação |
| --- | --- |
| 1. Instalação sem cloud | Simulação de ausência confirmada e upload inicial. |
| 2. Local sem internet | Transporte indisponível mantém o perfil local. |
| 3. Cloud sem local | Testes existentes de perfil/primeira adoção. |
| 4. Local mais novo | 153/149 conserva 153; história remota divergente inferior gera conflito. |
| 5. Cloud mais novo | 153/160 validado e local limpo adota; local alterado durante espera não adota. |
| 6. Iguais | `IN_SYNC`, também depois de round-trip JSON int/float. |
| 7. Queda no upload | Falha controlada mantém perfil e fila. |
| 8. Queda no download | Falha controlada não vira ausência e não troca perfil. |
| 9. Fechar durante save | Estado de disco interrompido simulado: temp completo e principal/backup corrompidos. Kill real no Android pendente. |
| 10. Fechar durante upload | Espera/gate/shutdown simulados; shutdown do SDK foi testado durante autenticação. Upload real interrompido no Android pendente. |
| 11. Background durante EOS | Notifications/gates simulados; Activity/SDK Android pendentes. |
| 12. Retorno | Resumo/gates exercitados; retomada real Android pendente. |
| 13. Login demora | Waiter/timeout simulado e login real interrompido. Delay/expiração completa no aparelho pendentes. |
| 14. Login falha | Bloqueio de autenticação/identidade e erros classificados; credencial Epic inválida real não foi provocada. |
| 15. Internet retorna | Transporte falha e depois confirma a revision pendente. Rede Android real pendente. |
| 16. Gameplay durante upload | `SaveService.grant_coins` real enquanto envio controlado espera; memória, disco e dirty preservados. |
| 17. Callback antigo | IDs antigos/tardios ignorados; operação atual só recebe sua conclusão. |
| 18. JSON cloud corrompido | JSON quebrado, alteração com JSON válido, schema/revision/shape inválidos rejeitados. |
| 19. Local inválido/backup válido | Recuperação e preservação do último backup válido. |
| 20. Navegação rápida | Perfil/menu reais alternados durante fluxo da cena principal. |
| 21. Saves sequenciais | Gravações sequenciais, metadados/fila/backup e upload com nova transação. |
| 22. Android prolongado | Pendente: `adb devices` não encontrou aparelho conectado. |

## Warnings, erros e bloqueios de verificação

As execuções finais de jogo e os testes proporcionais tiveram **zero warnings e
zero erros de parser/runtime** na saída e nos logs. A última análise estática
respondeu para todos os scripts consultados com **zero diagnósticos**.
`INVALID_INTEGRITY` na suíte de segurança corresponde a arquivos deliberadamente
adulterados pelos testes; `FAILED stage=open_temp` corresponde aos cenários
deliberados de falha central (missões) e falha do espelho (segurança). Não são
falhas de saves reais.

O painel Debugger foi destinatário de uma execução pelo servidor remoto do editor,
mas sua conferência visual final ficou pendente: o helper de computer-use falhou
ao iniciar o kernel, inclusive após o reset permitido. A análise estática via LSP
foi usada adicionalmente para detectar os warnings que uma abertura headless não
mostra; não substitui a exigência de inspecionar esse painel.

Uma segunda instância de editor não conseguiu copiar a DLL temporária do EOSG,
pois a instância de validação já a usava. Não se considerou esse resultado como
teste aprovado ou defeito de gameplay. A execução normal continuou funcionando.
Durante a inicialização do LSP, cópias históricas dentro de `.tooling/clean-import-*`
também produziram conflitos de classes duplicadas; os caminhos no log identificam
esses artefatos. O diagnóstico acima consulta separadamente os scripts atuais do
Git e os novos scripts desta tarefa. Não foram apagados snapshots do usuário.

## Desempenho e limites restantes

Medição Windows, cinco gravações por fixture, diretórios separados, sem publicar
conteúdo do perfil:

| Perfil | Writer anterior, média / pico | Writer corrigido, média / pico |
| --- | --- | --- |
| 5,1 KB | 12,40 / 24,07 ms | 23,57 / 29,91 ms |
| 455 KB | 127,18 / 137,34 ms | 90,26 / 104,84 ms |

Evidência: `.tooling/save-audit-performance-comparison.log`. A primeira versão
da proteção de integridade chegou a 528 ms de média / 620 ms de pico no perfil
grande; foi substituída por serialização/hash nativos, verificação exata dos
bytes e cache pequeno de hashes do principal. Isso elimina reconstruções
recursivas repetidas sem dispensar a detecção de alteração do arquivo.

O perfil grande melhorou em relação à base, mas a escrita continua síncrona e
supera o orçamento de um frame; o perfil pequeno também tem custo adicional de
backup/verificação. Não é possível declarar o critério Android de frame time
atendido com esses números. A amostra observou cerca de 2,85 MB adicionais de
memória estática após cinco gravações grandes; isso não mede pico de memória,
nem demonstra ausência de crescimento em execução prolongada. Medir touch,
spikes, física/IA e memória no aparelho permanece obrigatório. Uma mudança para
writer assíncrono exige revisar o contrato síncrono das APIs existentes; não foi
feita uma confirmação falsa de persistência apenas por enfileirar uma gravação.

Também permanecem como limites:

- Simultaneidade é serializada dentro desta instalação. Player Data Storage
  neste adapter não oferece comparação e troca por revision; dois aparelhos
  enviando ao mesmo tempo ainda exigem teste e autoridade/journal de servidor
  para uma garantia global contra o último writer remoto sobrescrever outro.
- Timeout de autenticação sem request ID exige reiniciar o processo; permitir
  nova tentativa consumindo callback velho seria inseguro.
- Saves anteriores sem checksum não têm prova criptográfica de integridade;
  recebem validação de JSON/schema e são protegidos na próxima gravação.
- Não houve novo tombstone nem sessão prolongada no Android com estas alterações.
- Não houve upload real de um perfil de produção nem mudança dos binários EOSG.

## Roteiro adb / logcat

Usar um aparelho com **build que contenha estas alterações**, somente quando o
usuário fornecer ou solicitar explicitamente o artefato Android. Um APK já
instalado anterior não valida o código novo. Não desinstalar nem limpar os dados.
Para casos destrutivos de corrupção/kill durante gravação, usar conta e instalação
de teste, com cópias prévias do progresso.

```powershell
$auditPackage = 'com.AleTecnoApps2.midnightrunout'
$auditDir = Join-Path $PWD '.tooling\android-save-audit'
New-Item -ItemType Directory -Force -Path $auditDir | Out-Null
adb devices
adb logcat -d -b crash -v threadtime > (Join-Path $auditDir 'crash-before.txt')
adb logcat -c
adb shell dumpsys gfxinfo $auditPackage reset
adb shell monkey -p $auditPackage -c android.intent.category.LAUNCHER 1
# Manter esta captura em um terminal dedicado durante os cenários:
adb logcat -v threadtime -b main -b system -b crash > (Join-Path $auditDir 'session.log')
```

Em outro terminal, executar e anotar o horário/revisions de cada caso:

1. Início fechado com local existente, internet desligada; jogar e salvar.
   Confirmar carteira/campanha após reinício e que o gameplay não esperou cloud.
2. Reativar Wi-Fi/dados. Aguardar retry (máximo intervalo 60 s), confirmar somente
   a revision enviada e que nova mudança durante upload permaneceu pendente.
3. Em conta de teste, criar progresso divergente em PC/aparelho. Conferir as três
   opções da UI, cópias de conflito e ausência de escolha automática.
4. Durante leitura/envio, pressionar Home; aguardar; abrir de novo. Repetir com
   bloqueio/desbloqueio de tela, Wi-Fi desligado/ligado e troca rápida de telas.
5. Apenas na instalação de teste, interromper o processo durante gravação/envio
   (`adb shell am force-stop $auditPackage`), reabrir e conferir recuperação.
6. Repetir 30–60 minutos com perfil pequeno e grande, mirando, usando touch e IA.
   Coletar frame time/spikes no profiler Godot; `gfxinfo` ajuda a detectar jank,
   mas não substitui a medição dos frames renderizados pelo motor.

```powershell
adb shell dumpsys meminfo $auditPackage > (Join-Path $auditDir 'meminfo.txt')
adb shell dumpsys gfxinfo $auditPackage framestats > (Join-Path $auditDir 'framestats.txt')
adb logcat -d -b crash -v threadtime > (Join-Path $auditDir 'crash-after.txt')
Select-String -Path (Join-Path $auditDir 'session.log') -Pattern '\[CLOUD_SAVE\]|\[LOCAL_SAVE\]|SCRIPT ERROR|Fatal signal|FATAL EXCEPTION|SIGSEGV|RefCounted|EOSG'
```

Se ocorrer crash nativo, guardar o buffer `crash`, um `adb bugreport` e tombstone
quando acessível; simbolizar com os símbolos correspondentes exatamente ao build.
Correlacionar stack, horário, operation_id, revision, lifecycle e resultado EOS.
No editor, limpar somente entradas históricas antes da última execução, iniciar
o jogo desde fechado, repetir conflito/retomada e confirmar **zero warnings e
zero erros** no Debugger, saída e logs recentes. Aceite final depende desses passos.
