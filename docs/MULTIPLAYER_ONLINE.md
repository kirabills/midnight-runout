# Multiplayer online com Epic Online Services

O Versus Online usa Epic Online Services (EOS) para autenticação por aparelho,
descoberta, lobbies públicos e transporte P2P nativo. O modo local,
campanha e menus continuam funcionando sem internet ou credenciais EOS.

## Arquitetura

```text
EOSManager (inicialização + Connect Device ID)
    ↓
EOSLobbyManager (busca, lobby, P2P e reconexão)
    ↓
MultiplayerManager (protocolo, sequência, validação e estado da partida)
    ↓
PoolSimulation (física e regras autoritativas já existentes)
```

`PoolStateCodec` transforma o estado visual da mesa em um pacote binário
compacto. O limite rígido do pacote EOS P2P é 1.170 bytes; um rack completo permanece
abaixo dele sem fragmentação, Base64 ou criação de objetos por frame.

### Versões validadas

- Godot: `4.7.1.stable`;
- EOSG: `2.3.0`;
- Epic Online Services SDK incluído pelo EOSG: `1.19.1.2`;
- protocolo binário do jogo: `PoolStateCodec.VERSION == 4`.

O `EOSLobbyManager.PROTOCOL_VERSION` deve continuar apontando diretamente para
`PoolStateCodec.VERSION`. Não mantenha uma segunda constante manual: lobby e
codec fora de sincronia permitem que um cliente antigo entre na sala e descarte
silenciosamente todos os snapshots.

## Configuração do Developer Portal

Crie Product, Sandbox e Deployment no Epic Games Developer Portal. O client
policy usado pelo jogo deve ser do tipo `Peer2Peer` e permitir `Connect` e
`Lobbies`. Para o
login móvel sem tela externa, habilite Device ID no produto/deployment.

Preencha no `project.godot`:

```ini
[eos]
product_name="Midnight Runout"
product_version="1.0.0"
product_id="..."
sandbox_id="..."
deployment_id="..."
client_id="..."
client_secret=""
```

Mantenha `client_secret` vazio no arquivo versionado. Grave a credencial local
antes de iniciar o jogo ou gerar uma build:

```powershell
$env:EOS_CLIENT_SECRET = "..."
./tools/provision_eos_credentials.ps1
```

O script cria `eos_credentials.local.cfg`, ignorado pelo Git e incluído pelos
presets de exportação para que Android e Windows não dependam de variáveis de
ambiente em runtime. `EOS_ENCRYPTION_KEY` é opcional apenas para partidas
online, mas obrigatório para o Cloud Save do perfil. Valores definidos nas
variáveis `EOS_PRODUCT_ID`, `EOS_SANDBOX_ID`, `EOS_DEPLOYMENT_ID`,
`EOS_CLIENT_ID`, `EOS_CLIENT_SECRET` e `EOS_ENCRYPTION_KEY` substituem a
configuração local, o que permite usar credenciais diferentes no pipeline.
Nunca registre esses valores em logs nem os inclua em commits. Se uma
credencial tiver sido versionada anteriormente, revogue-a no Developer Portal
e gere outra antes de publicar uma nova build.

## Fluxos disponíveis

- A tela `OnlineModeSelectionScreen` aparece primeiro e exige a confirmação de
  Bola 8 ou Modo 61. Nenhuma criação de sala ou entrada de código é exibida
  antes dessa confirmação.
- `PARTIDA RÁPIDA`: busca lobby `waiting`, com modo, protocolo e vaga
  compatíveis. Se nenhum existir, cria uma sala pública.
- `CRIAR SALA`: cria lobby e mostra código de seis caracteres, perfil do
  anfitrião e vaga do rival.
- `ENTRAR COM CÓDIGO`: busca uma sala ainda não iniciada. O `LineEdit` usa o
  construtor Android centralizado, limite de seis caracteres e teclado virtual
  explícito.
- Criar e entrar são abas mutuamente exclusivas; apenas a ação ativa permanece
  na árvore visual.
- A estrutura do `EOSLobbyManager.create_lobby(..., public_lobby)` já separa
  permissão pública e privada para convites/códigos futuros.

Ao entrar o segundo membro, o lobby muda de `waiting` para `playing`; assim uma
partida iniciada não aparece no matchmaking.

O fluxo visual fica modularizado em:

- `ui/online/online_mode_selection_screen.gd`: escolha e confirmação das regras;
- `ui/online/online_mode_card.gd`: cartão e preview real de cada modo;
- `ui/online/online_room_setup_screen.gd`: partida rápida, criação e entrada;
- `ui/app/online_flow.gd`: coordenação de navegação e eventos, sem construir a UI;
- `network/online_mode_catalog.gd`: catálogo único dos modos aceitos.

A separação segue referências de UX de jogos mobile: escolha do modo antes da
partida, uma ação primária de matchmaking e um caminho privado por código. As
referências estudadas foram o fluxo oficial do
[8 Ball Pool](https://support.miniclip.com/hc/en-us/articles/360020665798--How-to-start-playing-8-Ball-Pool)
e o [Game Lobby Sample da Unity](https://github.com/Unity-Technologies/com.unity.services.samples.game-lobby).

## Autoridade, sincronização e segurança

O anfitrião continua sendo a única autoridade sobre física, regras, turnos,
relógio e resultado. Durante bola na mão, quem possui a vez envia prévias
limitadas a 20 Hz e uma confirmação confiável da posição da branca; o receptor
valida proprietário da vez, limites e colisões antes de aplicar. Força, efeito,
turno, estado da partida e posição são validados novamente pela simulação
autoritativa.

- tacadas e movimento visual do taco são eventos com ID/ordem;
- snapshots compactos são enviados a 15 Hz somente com bolas em movimento;
- durante o movimento, snapshots e poses contínuas usam entrega sem
  retransmissão para que uma perda não bloqueie posições novas; a sequência do
  protocolo descarta pacotes atrasados, enquanto eventos de início/fim, tacadas
  e estados parados continuam confiáveis;
- estados parados, início/fim de tacada e mudanças de turno são enviados por
  evento;
- o relógio de 20–30 segundos avança somente no anfitrião e é replicado ao
  convidado quando o segundo exibido muda, evitando duas expirações concorrentes;
- snapshots atrasados são descartados por sequência;
- hash e ACK detectam corrupção/divergência e provocam reenvio autoritativo;
- ping é medido a cada três segundos, sem polling agressivo;
- o cliente remoto interpola correções visuais, usa uma previsão curta e limitada
  entre snapshots e não executa uma segunda física potencialmente diferente entre
  Android e desktop;
- ao encaçapar, o cliente conclui a queda visual na caçapa antes de iniciar a
  animação da bola na gaveta.

O resultado nunca é aceito como uma mensagem `eu ganhei`: ele existe apenas no
snapshot produzido depois de a simulação do anfitrião avaliar a tacada.

### Sincronização do modo e fim do sorteio

O modo escolhido viaja como atributo `mode` do lobby e também dentro de todo
snapshot autoritativo (`game_mode`). O snapshot é a última fonte de verdade. Se
um cliente iniciar por fallback em Bola 8 e receber um estado autoritativo de
Modo 61, `OnlineFlow.on_state_received()` reconstrói a partida no modo correto
antes de aplicar o estado.

Esse caminho é obrigatório para evitar o bug em que o convidado permanece em
`SORTEANDO`: o overlay só pode ser liberado depois de o primeiro snapshot
autoritativo restaurar o resultado do sorteio, o jogador inicial e a condição de
bola na mão. Bola 8 e Modo 61 devem usar exatamente o mesmo handshake; regras e
HUD diferem apenas depois da sincronização inicial.

### Perfil do adversário

Depois que a mesa fica pronta, cada participante envia uma mensagem compacta
`PROFILE` com nome, avatar e nível. `MultiplayerManager.remote_profile` é a
fonte única para o HUD e a tela de resultado. O resultado nunca deve copiar o
avatar local nem substituir um perfil válido por `CONVIDADO`/`ANFITRIÃO`.

Ao encerrar ou expirar a sessão, o perfil remoto e os contadores de sequência
devem ser limpos para não vazarem para a próxima partida. Se o pacote ainda não
chegou, a UI pode exibir o rótulo genérico temporário e deve se atualizar pelo
sinal `remote_profile_received`, sem polling por frame.

### Orçamento de pacotes e desempenho medido

Valores de referência medidos com o rack completo:

| Pacote | Tamanho |
| --- | ---: |
| Snapshot Bola 8 | 732 bytes |
| Snapshot Modo 61 | 732 bytes |
| Pior estado coberto pelo teste | 828 / 900 bytes |
| Perfil | 22 bytes |
| Tacada | 40 bytes |
| Pose do taco | 36 bytes |
| Bola na mão | 21 bytes |
| Frase rápida / emoji | 13 bytes |
| Revanche | 13 bytes |

O orçamento interno de snapshots é 900 bytes, deixando 270 bytes de folga até
o limite EOS de 1.170. Não adicione strings, dicionários serializados ou histórico
ao snapshot. Dados novos devem ser compactos e acompanhados de teste de pior caso.

No perfil local de 600 frames, o cliente online consumiu aproximadamente
`0,078 ms` por frame em movimento (`p95 0,135 ms`, máximo `0,195 ms`) e
`0,002 ms` parado. A UI online não possui `_process()` próprio; cartões, status,
abas e perfis mudam somente por evento.

## Reconexão e saída

Uma ausência temporária abre uma janela de 20 segundos. Durante esse período a
UI informa `RECONECTANDO`, o lobby permanece reservado e, ao retorno, o último
snapshot autoritativo é solicitado/reenviado. Após o prazo a partida é encerrada
e o lobby é liberado. A autoridade física não migra: se o anfitrião sair de vez,
a partida termina em vez de produzir dois resultados divergentes.

## Frases rápidas, emojis e revanche

Durante a partida, o botão de mensagem abre somente o catálogo fechado de seis
frases e doze emojis. Não existe campo de texto livre. O pacote transporta apenas
sequência e identificador, rejeita duplicatas e aplica intervalo mínimo de 1,2 s
entre envios para evitar spam e tráfego desnecessário no Android.

No resultado online, `PEDIR REVANCHE` registra a intenção local e mantém a sala
EOS atual. A nova rodada só começa quando os dois jogadores confirmam. O host
envia o evento autoritativo de início, descarta o snapshot final anterior e gera
o primeiro estado da nova mesa; o convidado aguarda esse estado em vez de criar
uma regra paralela. Sair do resultado encerra normalmente a sessão.

## Android

O export usa somente `arm64-v8a`, internet, estado da rede e Wi-Fi. O template
Gradle precisa incluir o AAR do EOS e inicializar `EOSSDK` na Activity; o script
`tools/configure_eos_android.ps1` reaplica essa configuração após a reinstalação
do template Android.

## Testes

```powershell
godot --headless --path . --script tests/run_network_smoke.gd
godot --headless --path . --script tests/run_online_opening_sync_tests.gd
godot --headless --path . --script tests/run_ui_flow_tests.gd
godot --headless --path . --script tests/run_performance_profile.gd
godot --headless --path . --script tests/run_online_relay_smoke.gd
```

`run_network_smoke.gd` verifica codec, hash, sequência, perfil, Bola 8, Modo 61,
16 bolas e os limites de 900/1.170 bytes. `run_online_opening_sync_tests.gd`
executa o mesmo início de partida nos dois modos e só passa se host e cliente
saírem de `SORTEANDO`. `run_ui_flow_tests.gd` valida a separação das telas,
teclado Android, escolha do Modo 61, perfil remoto no HUD/resultado e recuperação
do fallback de modo. O relay smoke cria e remove um lobby real; sem credenciais
ele informa `SKIP` sem impedir os testes offline.

Sempre execute os testes de UI com dados de usuário isolados ou restaure o save
de fixture; compras e configurações persistidas por uma execução anterior podem
produzir falsos negativos fora do multiplayer. A validação final também deve
abrir a cena principal graficamente, percorrer as duas telas online e conferir
os logs sem warnings ou erros.

## Invariantes para futuras alterações

- selecionar o modo antes de procurar/criar/entrar em sala;
- filtrar matchmaking por modo e versão de protocolo;
- tratar o primeiro snapshot autoritativo como fonte final do modo;
- manter o perfil remoto até a tela de resultado e limpá-lo no fim da sessão;
- iniciar revanche somente após confirmação dos dois jogadores, preservando a autoridade do host;
- transportar frases e emojis por identificador de catálogo, nunca por texto livre;
- não enviar snapshots parados continuamente;
- manter snapshot de pior caso abaixo de 900 bytes;
- não adicionar polling, reconstrução de layout ou busca na `SceneTree` por frame;
- preservar touch targets mínimos e teclado virtual explícito no Android;
- comparar sempre Bola 8 e Modo 61 no teste de abertura.
