// node gen/seams.js [check] : closes the corners of the ground.
// world.cliff moves every wall of earth 0.15 and every lip of grass 0.55 outwards along its own normal, so at an outer corner two neighbours do not meet and
// the sky shines through. Here every such corner in game/assets/Ground gets the missing piece. Safe to run again: closed corners are skipped.
const fs = require("fs"), path = require("path");
const G = path.join(__dirname, "../game/assets/Ground"), WALL = 0.15, LIP = 0.55, check = process.argv.includes("check");
const sub = (a, b) => a.map((v, i) => v - b[i]), dot = (a, b) => a.reduce((s, v, i) => s + v * b[i], 0), len = (a) => Math.sqrt(dot(a, a));
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
function read(f) {
  const b = Buffer.from(fs.readFileSync(f, "utf8"), "base64"), h = b.readUInt32LE(0), H = JSON.parse(b.toString("utf8", 4, 4 + h)); let o = 4 + h;
  return H.map((x) => {
    const p = [], c = [], t = [], k = [];
    for (let i = 0; i < x.v; i++, o += 6) p.push([0, 1, 2].map((j) => b.readUInt16LE(o + 2 * j) / 65535 * x.sz[j] + x.lo[j]));
    for (let i = 0; i < x.c; i++, o += 3) c.push([b[o], b[o + 1], b[o + 2]]);
    for (let i = 0; i < x.t; i++, o += 6) t.push([0, 2, 4].map((j) => b.readUInt16LE(o + j)));
    for (let i = 0; i < x.t; i++) k.push(b[o++]);
    return { x, p, c, t, k };
  });
}
function write(f, Ls) {
  const parts = [], H = Ls.map((L) => {
    if (L.add) { // new points: the box may grow, equal points become one
      const all = L.p.concat(...L.add.map((a) => a.tri)), lo = [0, 1, 2].map((j) => all.reduce((m, p) => Math.min(m, p[j]), 1e9)), hi = [0, 1, 2].map((j) => all.reduce((m, p) => Math.max(m, p[j]), -1e9));
      const L4 = (v) => Math.round(v * 1e4) / 1e4, l = lo.map(L4), sz = hi.map((v, j) => L4(Math.max(v - lo[j], 1e-3))), ids = new Map(), V = [];
      const id = all.map((p) => { const q = p.map((v, j) => Math.min(65535, Math.max(0, Math.round((v - l[j]) / sz[j] * 65535)))), s = q.join(); if (!ids.has(s)) { ids.set(s, V.length); V.push(q); } return ids.get(s); });
      let n = L.p.length; const t = L.t.map((a) => a.map((i) => id[i])), k = L.k.slice();
      for (const a of L.add) { t.push([id[n], id[n + 1], id[n + 2]]); n += 3; k.push(a.k); }
      if (V.length > 65535 || t.length * 3 > 60000 * 3) throw new Error("too big " + f);
      Object.assign(L, { q: V, t, k }); L.x = { ...L.x, v: V.length, t: t.length, lo: l, sz };
    } else L.q = L.p.map((p) => p.map((v, j) => Math.round((v - L.x.lo[j]) / L.x.sz[j] * 65535)));
    const b = Buffer.alloc(L.q.length * 6 + L.c.length * 3 + L.t.length * 7); let o = 0;
    for (const p of L.q) for (const v of p) o = b.writeUInt16LE(v, o);
    for (const c of L.c) for (const v of c) o = b.writeUInt8(v, o);
    for (const t of L.t) for (const v of t) o = b.writeUInt16LE(v, o);
    for (const k of L.k) o = b.writeUInt8(k, o);
    parts.push(b); return L.x;
  });
  const h = Buffer.from(JSON.stringify(H)), n = Buffer.alloc(4); n.writeUInt32LE(h.length);
  fs.writeFileSync(f, Buffer.concat([n, h, ...parts]).toString("base64"));
}
const flat = (p) => [p[0], p[2]], R = (v, k) => Math.round(v * k);
function quads(files) { // upright rectangles of the earth
  const out = [];
  for (const [f, Ls] of files) for (const L of Ls) {
    if (L.x.n !== "Body") continue;
    const seen = new Set();
    L.t.forEach((t, i) => {
      const p = t.map((j) => L.p[j]); let n = cross(sub(p[1], p[0]), sub(p[2], p[0])); const l = len(n); if (l < 1e-9) return; n = n.map((v) => v / l);
      if (Math.abs(n[1]) > 0.02) return;
      const d = [-n[2], n[0]], s = p.map((v) => dot(flat(v), d)), a = flat(p[s.indexOf(Math.min(...s))]), b = flat(p[s.indexOf(Math.max(...s))]), ys = p.map((v) => v[1]), y0 = Math.min(...ys), y1 = Math.max(...ys);
      const key = [...a, ...b, y0, y1].map((v) => R(v, 10)).join() + "," + L.k[i]; if (seen.has(key)) return; seen.add(key);
      out.push({ f, L, k: L.k[i], a, b, n: flat(n), y0, y1, w: len(sub(b, a)) });
    });
  }
  return out;
}
function* corners(Q, e) { // pairs that begin at one corner of the outline and do not meet
  const at = new Map(), done = new Set(); Q.forEach((q, i) => { q.i = i; });
  for (const q of Q) {
    if (e === LIP && Math.abs(q.w - LIP) < 0.012) continue; // the end of a lip, not its front
    for (const [me, other] of [[q.a, q.b], [q.b, q.a]]) {
      const c = me.map((v, j) => v - q.n[j] * e), key = c.map((v) => R(v, 4)).join(); if (!at.has(key)) at.set(key, []);
      at.get(key).push({ c, p: me, t: sub(other, me).map((v) => v / Math.max(q.w, 1e-9)), q });
    }
  }
  for (const [key, l] of at) {
    const [x, z] = key.split(",").map(Number), near = []; for (const i of [-1, 0, 1]) for (const j of [-1, 0, 1]) near.push(...(at.get([x + i, z + j].join()) || []));
    for (const A of l) for (const B of near) {
      const q = A.q, r = B.q;
      if (q === r || len(sub(A.c, B.c)) > 0.03 || Math.abs(q.y1 - r.y1) > 0.04 || dot(q.n, r.n) > 0.99999 || dot(A.t, r.n) > -1e-3 || dot(B.t, q.n) > -1e-3) continue;
      if (e === WALL && Math.abs(q.y0 - r.y0) > 0.04 || len(sub(A.p, B.p)) < 0.004) continue;
      const id = Math.min(q.i, r.i) + ":" + Math.max(q.i, r.i); if (done.has(id)) continue; done.add(id);
      yield { c: A.c, a: A.p, b: B.p, q, r };
    }
  }
}
const face = (p, out) => dot(cross(sub(p[1], p[0]), sub(p[2], p[0])), out) > 0 ? p : [p[0], p[2], p[1]];
for (let w = 1; w <= 5; w++) {
  const files = new Map(fs.readdirSync(G).filter((n) => n.startsWith(`W${w}_`)).sort().map((n) => [path.join(G, n), read(path.join(G, n))])), Q = quads(files), have = new Map(), count = [0, 0], touched = new Set(); let wide = 0;
  const spot = (a, b, y) => [R((a[0] + b[0]) / 2, 20), R((a[1] + b[1]) / 2, 20), R(y, 10)];
  for (const q of Q) { const s = spot(q.a, q.b, q.y1).join(); if (!have.has(s)) have.set(s, []); have.get(s).push(q.w); }
  const closed = (a, b, y) => { const [i, j, k] = spot(a, b, y), l = len(sub(a, b)); for (const u of [-1, 0, 1]) for (const v of [-1, 0, 1]) for (const n of [-1, 0, 1]) if ((have.get([i + u, j + v, k + n].join()) || []).some((x) => Math.abs(x - l) < 0.02)) return true; return false; };
  const show = [];
  for (const [n, e] of [[0, WALL], [1, LIP]]) for (const { c, a, b, q, r } of corners(Q, e)) {
    if (closed(a, b, q.y1)) continue;
    const L = q.L, y0 = Math.max(q.y0, r.y0), y1 = q.y1, o = [q.n[0] + r.n[0], 0, q.n[1] + r.n[1]], v = (p, y) => [p[0], y, p[1]], t = (L.add = L.add || []); touched.add(q.f); count[n]++; const g = len(sub(a, b)); wide = Math.max(wide, g);
    if (g > 0.2 && y1 - y0 > 6 && show.length < 4 && n === 0) show.push([a[0], y0, y1, a[1], ...o].map((x) => +x.toFixed(2)));
    t.push({ tri: face([v(a, y0), v(b, y0), v(b, y1)], o), k: q.k }, { tri: face([v(a, y0), v(b, y1), v(a, y1)], o), k: q.k });
    if (n) {
      const tone = (s) => { const want = L.c[q.k].map((x) => Math.min(255, 255 * ((x / 255) ** 2.2 * s) ** (1 / 2.2))); let best = 0, m = 1e9; L.c.forEach((x, i) => { const d = Math.max(...x.map((h, j) => Math.abs(h - want[j]))); if (d < m) { m = d; best = i; } }); return best; };
      t.push({ tri: face([v(c, y1), v(a, y1), v(b, y1)], [0, 1, 0]), k: tone(1 / 0.94) }, { tri: face([v(c, y0), v(a, y0), v(b, y0)], [0, -1, 0]), k: tone(0.6 / 0.94) });
    }
  }
  if (!check) for (const f of touched) write(f, files.get(f));
  console.log(`world ${w}: earth ${count[0]}, grass ${count[1]}, widest ${wide.toFixed(2)}, tiles ${touched.size}, of ${Q.length} faces`, JSON.stringify(show));
}
