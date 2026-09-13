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
ambiente em runtime. `EOS_ENCRYPTION_KEY` é opcional. Valores definidos nas
variáveis `EOS_PRODUCT_ID`, `EOS_SANDBOX_ID`, `EOS_DEPLOYMENT_ID`,
`EOS_CLIENT_ID`, `EOS_CLIENT_SECRET` e `EOS_ENCRYPTION_KEY` substituem a
configuração local, o que permite usar credenciais diferentes no pipeline.
Nunca registre esses valores em logs nem os inclua em commits. Se uma
credencial tiver sido versionada anteriormente, revogue-a no Developer Portal
e gere outra antes de publicar uma nova build.

## Fluxos disponíveis

- `PROCURAR PARTIDA PÚBLICA`: busca lobby `waiting`, com protocolo compatível e
  vaga. Se nenhum existir, cria uma sala pública.
- `CRIAR SALA`: cria lobby público e mostra código de seis caracteres.
- `CONECTAR`: busca uma sala ainda não iniciada pelo código.
- A estrutura do `EOSLobbyManager.create_lobby(..., public_lobby)` já separa
  permissão pública e privada para convites/códigos futuros.

Ao entrar o segundo membro, o lobby muda de `waiting` para `playing`; assim uma
partida iniciada não aparece no matchmaking.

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

## Reconexão e saída

Uma ausência temporária abre uma janela de 20 segundos. Durante esse período a
UI informa `RECONECTANDO`, o lobby permanece reservado e, ao retorno, o último
snapshot autoritativo é solicitado/reenviado. Após o prazo a partida é encerrada
e o lobby é liberado. A autoridade física não migra: se o anfitrião sair de vez,
a partida termina em vez de produzir dois resultados divergentes.

## Android

O export usa somente `arm64-v8a`, internet, estado da rede e Wi-Fi. O template
Gradle precisa incluir o AAR do EOS e inicializar `EOSSDK` na Activity; o script
`tools/configure_eos_android.ps1` reaplica essa configuração após a reinstalação
do template Android.

## Testes

```powershell
godot --headless --path . --script tests/run_network_smoke.gd
godot --headless --path . --script tests/run_online_relay_smoke.gd
```

O primeiro teste é totalmente local e verifica codec, hash, sequência, 16 bolas
e limite P2P. O segundo cria e remove um lobby real; sem credenciais configuradas
ele informa `SKIP` sem impedir os testes offline.
