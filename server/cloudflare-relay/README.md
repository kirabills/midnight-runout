# Midnight Runout relay

Servidor WebSocket mínimo para salas de dois jogadores. Ele apenas encaminha o
estado do anfitrião e as ações do convidado; nenhuma física roda na nuvem.

## Publicação

1. `npm install`
2. `npx wrangler login`
3. `npm run deploy`
4. Copie a URL `https://...workers.dev` para `network/versus_relay_url` no
   `project.godot`.

Publicação atual:
`https://midnight-runout-relay.midnight-relay.workers.dev`

Os dois celulares fazem somente conexões HTTPS/WebSocket de saída. Não é preciso
digitar IP, usar UPnP ou abrir porta UDP no roteador.
