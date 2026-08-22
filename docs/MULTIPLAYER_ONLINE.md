# Versus online

O Versus Online usa salas de seis caracteres sobre WebSocket seguro. O primeiro
jogador cria a sala e envia somente o código ao convidado. Ambos os aparelhos
abrem uma conexão de saída para o relay; não há IP para digitar, UPnP, CGNAT ou
porta UDP no roteador.

## Fluxo

1. No primeiro aparelho, abra `VERSUS ONLINE` e toque em `CRIAR SALA`.
2. Envie o código exibido ao segundo jogador.
3. No segundo aparelho, informe o código e toque em `CONECTAR`.
4. A partida começa quando o servidor confirma os dois jogadores.

## Autoridade e desempenho

O aparelho anfitrião executa física e regras. O convidado envia apenas tacadas e
posições confirmadas da bola branca. Snapshots autoritativos são enviados a 20 Hz
somente enquanto as bolas se movem; estados parados são sincronizados por evento.
Isso elimina tráfego e atualizações contínuas enquanto alguém está mirando.

O relay em `server/cloudflare-relay` é um Cloudflare Worker com Durable Object por
código de sala. Ele não executa física, não persiste partidas e aceita no máximo
um anfitrião e um convidado.

## Segurança e limites

- O relay só permite `state` do anfitrião e `shot`/`placement` do convidado.
- A simulação autoritativa valida força, efeito, turno e posição da branca.
- Objetos GDScript não são desserializados da rede.
- Pacotes acima de 256 KiB são rejeitados.
- Power-ups e recompensas de moedas permanecem desativados no versus.
