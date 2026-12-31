// The join code service for Thunder R. It only introduces two players to each other: the game itself never passes through here.
// A host asks for a code and keeps asking for news. A friend sends the code. Their connection details are handed across, and that is all.
const LETTERS = "23456789ABCDEFGHJKMNPQRSTUVWXYZ"; // none that look alike
const FRIENDS = 10, WAITING = 120, BIG = 24000, QUIET = 90000, SWEEP = 300000;
const say = (o, status = 200) => new Response(JSON.stringify(o), { status, headers: { "content-type": "application/json", "cache-control": "no-store" } });
const secret = () => [...crypto.getRandomValues(new Uint8Array(18))].map(b => b.toString(16).padStart(2, "0")).join("");
const newCode = () => [...crypto.getRandomValues(new Uint32Array(6))].map(n => LETTERS[n % LETTERS.length]).join("");
const good = c => typeof c === "string" && c.length === 6 && [...c].every(x => LETTERS.includes(x));

// Ways to find each other. The relay is only used when the two homes cannot reach each other directly.
async function ways(env) {
  const list = [{ urls: ["stun:stun.cloudflare.com:3478"] }];
  if (!env.TURN_KEY_ID || !env.TURN_KEY_API_TOKEN) return list;
  try {
    const r = await fetch(`https://rtc.live.cloudflare.com/v1/turn/keys/${env.TURN_KEY_ID}/credentials/generate-ice-servers`, { method: "POST", headers: { authorization: `Bearer ${env.TURN_KEY_API_TOKEN}`, "content-type": "application/json" }, body: JSON.stringify({ ttl: 43200 }) });
    if (!r.ok) return list;
    for (const s of [(await r.json()).iceServers].flat()) {
      const urls = [s.urls].flat().filter(u => u.startsWith("turn:") && u.includes("transport=udp") && !u.includes(":53?"));
      if (urls.length && s.username) list.push({ urls, username: s.username, credential: s.credential });
    }
  } catch { }
  return list;
}

export default {
  async fetch(request, env) {
    const path = new URL(request.url).pathname;
    if (request.method !== "POST" || !["/host", "/join", "/poll", "/close"].includes(path)) return say({ error: "Thunder R join codes" }, 404);
    if (path === "/host" || path === "/join") {
      const who = request.headers.get("cf-connecting-ip") || "?";
      if (env.LIMIT && !(await env.LIMIT.limit({ key: who })).success) return say({ error: "slow down" }, 429);
    }
    const text = await request.text(); let q;
    if (text.length > BIG) return say({ error: "too big" }, 413);
    try { q = JSON.parse(text); } catch { return say({ error: "unreadable" }, 400); }
    if (!q || typeof q !== "object") return say({ error: "unreadable" }, 400);
    const room = (code, what) => env.ROOMS.get(env.ROOMS.idFromName(code)).fetch("https://room" + path, { method: "POST", body: JSON.stringify(what) });
    if (path === "/host") {
      const v = String(q.v ?? "").slice(0, 20);
      if (good(q.code) && typeof q.key === "string" && q.key.length === 36) { // back after a break: the same code if nobody has it
        const r = await room(q.code, { key: q.key, v });
        if (r.ok) return say({ code: q.code, key: q.key, ice: await ways(env) });
      }
      for (let i = 0; i < 5; i++) {
        const code = newCode(), key = secret(), r = await room(code, { key, v });
        if (r.ok) return say({ code, key, ice: await ways(env) });
      }
      return say({ error: "busy" }, 503);
    }
    if (!good(q.code)) return say({ error: "no such code" }, 404);
    const r = await room(q.code, q);
    if (path !== "/join" || !r.ok) return r;
    return say({ ...(await r.json()), ice: await ways(env) });
  }
};

// One of these per code.
export class Room {
  constructor(ctx) { this.ctx = ctx; this.r = null; this.seen = 0; ctx.blockConcurrencyWhile(async () => { this.r = (await ctx.storage.get("room")) || null; }); }
  keep() { return this.ctx.storage.put("room", this.r); }
  box(key) { if (!this.r) return null; if (key === this.r.key) return { id: 1, b: this.r.host }; for (const id in this.r.friends) if (this.r.friends[id].key === key) return { id: +id, b: this.r.friends[id] }; return null; }
  put(b, m) { if (b.box.length < WAITING) b.box.push([++b.n, m]); }
  async fetch(request) {
    const path = new URL(request.url).pathname, q = await request.json();
    if (path === "/host") {
      if (this.r && this.r.key !== q.key && Date.now() - this.seen < SWEEP) return say({ error: "taken" }, 409);
      if (!this.r || this.r.key !== q.key) this.r = { key: q.key, v: q.v, next: 2, host: { box: [], n: 0, got: 0 }, friends: {} };
      this.seen = Date.now(); await this.keep(); await this.ctx.storage.setAlarm(Date.now() + SWEEP); return say({});
    }
    if (!this.r) return say({ error: "no such code" }, 404);
    if (path === "/join") {
      if (this.seen && Date.now() - this.seen > QUIET) return say({ error: "no such code" }, 404); // the host has gone
      const old = Object.keys(this.r.friends); if (old.length >= FRIENDS) delete this.r.friends[old[0]]; // those already playing no longer need their place here
      const id = this.r.next++, key = secret(); this.r.friends[id] = { key, box: [], n: 0, got: 0 };
      this.put(this.r.host, { from: id, join: true }); await this.keep(); return say({ id, key, v: this.r.v });
    }
    const me = this.box(q.key); if (!me) return say({ error: "not yours" }, 403);
    if (me.id === 1) this.seen = Date.now();
    if (path === "/close") { if (me.id === 1) { this.r = null; await this.ctx.storage.deleteAlarm(); await this.ctx.storage.deleteAll(); } return say({}); }
    let changed = false; const b = me.b, before = b.box.length;
    b.box = b.box.filter(m => m[0] > (+q.ack || 0)); changed = b.box.length !== before;
    for (const [n, to, m] of Array.isArray(q.out) ? q.out.slice(0, 60) : []) { // numbered, so sending twice does no harm
      if (!(n > b.got)) continue;
      b.got = n; changed = true; const at = me.id === 1 ? this.r.friends[to] : this.r.host; if (at) this.put(at, { from: me.id, m });
    }
    if (changed) await this.keep();
    return say({ box: b.box, got: b.got });
  }
  async alarm() {
    if (this.r && this.seen && Date.now() - this.seen < SWEEP) return this.ctx.storage.setAlarm(Date.now() + SWEEP);
    this.r = null; await this.ctx.storage.deleteAll();
  }
}
