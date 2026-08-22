const ROOM_PATTERN = /^[A-HJ-NP-Z2-9]{6}$/;
const ALLOWED_TYPES = new Set(["state", "shot", "placement"]);
const MAX_MESSAGE_BYTES = 262144;

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const match = url.pathname.match(/^\/room\/([A-HJ-NP-Z2-9]{6})$/);
    if (!match || request.headers.get("Upgrade")?.toLowerCase() !== "websocket") {
      return new Response("Midnight Runout relay", { status: 200 });
    }

    const role = url.searchParams.get("role");
    if (role !== "host" && role !== "guest") {
      return new Response("Invalid role", { status: 400 });
    }

    const room = match[1];
    if (!ROOM_PATTERN.test(room)) {
      return new Response("Invalid room", { status: 400 });
    }

    const id = env.MATCH_ROOMS.idFromName(room);
    return env.MATCH_ROOMS.get(id).fetch(request);
  },
};

export class MatchRoom {
  constructor(ctx) {
    this.ctx = ctx;
  }

  async fetch(request) {
    const pair = new WebSocketPair();
    const client = pair[0];
    const server = pair[1];
    const url = new URL(request.url);
    const role = url.searchParams.get("role");
    const existing = this.ctx.getWebSockets(role);

    if (existing.length > 0) {
      server.accept();
      server.send(JSON.stringify({ type: "error", message: role === "host" ? "Este código já está em uso." : "A sala já está cheia." }));
      server.close(1008, "slot occupied");
      return new Response(null, { status: 101, webSocket: client });
    }

    if (role === "guest" && this.ctx.getWebSockets("host").length === 0) {
      server.accept();
      server.send(JSON.stringify({ type: "error", message: "Sala não encontrada. Confira o código." }));
      server.close(1008, "room not found");
      return new Response(null, { status: 101, webSocket: client });
    }

    this.ctx.acceptWebSocket(server, [role]);
    if (role === "host") {
      server.send(JSON.stringify({ type: "waiting" }));
    } else {
      const host = this.ctx.getWebSockets("host")[0];
      host.send(JSON.stringify({ type: "paired", player: 0 }));
      server.send(JSON.stringify({ type: "paired", player: 1 }));
    }
    return new Response(null, { status: 101, webSocket: client });
  }

  async webSocketMessage(socket, message) {
    if (typeof message !== "string" || new TextEncoder().encode(message).length > MAX_MESSAGE_BYTES) {
      socket.close(1009, "message too large");
      return;
    }

    let data;
    try {
      data = JSON.parse(message);
    } catch {
      return;
    }
    if (!data || !ALLOWED_TYPES.has(data.type)) return;

    const isHost = this.ctx.getWebSockets("host").includes(socket);
    if ((data.type === "state" && !isHost) || (data.type !== "state" && isHost)) return;

    const targetRole = isHost ? "guest" : "host";
    for (const target of this.ctx.getWebSockets(targetRole)) {
      target.send(message);
    }
  }

  async webSocketClose(socket) {
	const wasHost = this.ctx.getTags(socket).includes("host");
    const targetRole = wasHost ? "guest" : "host";
    for (const target of this.ctx.getWebSockets(targetRole)) {
      target.send(JSON.stringify({ type: "opponent_left" }));
      if (wasHost) target.close(1001, "host left");
    }
  }

  async webSocketError(socket) {
    socket.close(1011, "socket error");
  }
}
