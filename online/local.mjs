// Runs worker.js on this PC only, for testing: node local.mjs [port]
import http from "node:http";
import worker, { Room } from "./worker.js";
const rooms = new Map();
const ctx = () => { const m = new Map(); return { blockConcurrencyWhile: f => f(), storage: { get: async k => structuredClone(m.get(k)), put: async (k, v) => void m.set(k, structuredClone(v)), deleteAll: async () => m.clear(), setAlarm: async () => { }, deleteAlarm: async () => { } } }; };
export const env = { ROOMS: { idFromName: n => n, get: n => ({ fetch: (u, o) => { if (!rooms.has(n)) rooms.set(n, new Room(ctx(), {})); return rooms.get(n).fetch(new Request(u, o)); } }) } };
export const serve = port => http.createServer(async (q, r) => {
  const b = []; for await (const c of q) b.push(c);
  const a = await worker.fetch(new Request("http://local" + q.url, { method: q.method, headers: { "cf-connecting-ip": "local" }, body: q.method === "POST" ? Buffer.concat(b) : undefined }), env);
  r.writeHead(a.status, Object.fromEntries(a.headers)); r.end(await a.text());
}).listen(port, "127.0.0.1");
if (process.argv[1]?.endsWith("local.mjs")) { serve(+process.argv[2] || 8787); console.log("codes on 127.0.0.1"); }
