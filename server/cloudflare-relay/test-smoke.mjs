const base = process.argv[2];
if (!base?.startsWith("wss://")) throw new Error("Provide the wss relay URL");

const alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
let room = "";
for (let index = 0; index < 6; index += 1) {
  room += alphabet[Math.floor(Math.random() * alphabet.length)];
}

const openSocket = (role) => new Promise((resolve, reject) => {
  const socket = new WebSocket(`${base}/room/${room}?role=${role}`);
  socket.addEventListener("open", () => resolve(socket), { once: true });
  socket.addEventListener("error", reject, { once: true });
});

const nextJson = (socket, expectedType) => new Promise((resolve, reject) => {
  const timeout = setTimeout(() => reject(new Error(`Timeout waiting for ${expectedType}`)), 10000);
  socket.addEventListener("message", (event) => {
    clearTimeout(timeout);
    const message = JSON.parse(event.data);
    if (message.type !== expectedType) reject(new Error(`Expected ${expectedType}, received ${message.type}`));
    else resolve(message);
  }, { once: true });
});

const host = await openSocket("host");
const waiting = await nextJson(host, "waiting");
void waiting;
const hostPaired = nextJson(host, "paired");
const guest = await openSocket("guest");
const guestPaired = nextJson(guest, "paired");
await Promise.all([hostPaired, guestPaired]);

const guestState = nextJson(guest, "state");
host.send(JSON.stringify({ type: "state", payload: "smoke-state" }));
if ((await guestState).payload !== "smoke-state") throw new Error("State relay mismatch");

const hostShot = nextJson(host, "shot");
guest.send(JSON.stringify({ type: "shot", angle: 0.25, power: 0.5, spin_x: 0, spin_y: 0, cue_id: "aurora" }));
if ((await hostShot).power !== 0.5) throw new Error("Shot relay mismatch");

guest.close(1000, "smoke complete");
host.close(1000, "smoke complete");
console.log(`CLOUDFLARE RELAY SMOKE: PASS • room ${room}`);
