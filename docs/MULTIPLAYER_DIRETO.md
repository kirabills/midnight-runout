# Versus direto

O Versus Direto usa ENet sobre UDP e mantém a física e as regras no aparelho anfitrião. O convidado envia somente sua tacada e recebe snapshots autoritativos da mesa. Isso evita que diferenças de desempenho entre celulares decidam o resultado.

## Mesma rede Wi-Fi

1. No primeiro aparelho, abra `VERSUS DIRETO` e escolha `CRIAR SOMENTE NA REDE LOCAL`.
2. Envie ao convidado o IP local mostrado, incluindo a porta `7358`.
3. No segundo aparelho, informe esse endereço e toque em `CONECTAR`.

## Pela internet

1. O anfitrião escolhe `CRIAR SALA ONLINE`.
2. O jogo procura um gateway UPnP em uma thread separada e tenta encaminhar somente a porta UDP `7358`.
3. Se o roteador aceitar, a tela mostra o IP público a ser enviado ao convidado.
4. O convidado pode informar `IP:porta`, um domínio ou um IPv6 entre colchetes com porta, como `[2001:db8::10]:7358`.

Se o UPnP falhar, a sala local continua ativa. O anfitrião pode encaminhar UDP `7358` manualmente no roteador. Em conexões com CGNAT, encaminhamento doméstico normalmente não basta; use uma VPN em malha entre os dois aparelhos ou hospede em uma rede com IPv4 público. Este modo é conexão direta e não inclui matchmaking nem relay central.

## Android

O preset de exportação já inclui as permissões normais `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE` e `CHANGE_WIFI_MULTICAST_STATE`. Não há solicitação de localização nem acesso aos arquivos do aparelho. Para estabilidade, mantenha o jogo em primeiro plano durante a partida; o Android pode suspender sockets quando o aplicativo fica muito tempo em segundo plano.

## Segurança e limites

- A sala aceita apenas um convidado.
- RPCs de jogada são aceitos somente do peer conectado e apenas no turno correto.
- Força, efeito e posição da bola branca são validados e limitados pelo anfitrião.
- Power-ups e recompensas de moedas ficam desativados no versus.
- Ao sair, o peer é fechado e qualquer mapeamento UPnP criado pelo jogo é removido.
