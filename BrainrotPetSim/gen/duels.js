// node gen/duels.js [world] : flat free places for duels in every world -> game/src/server/DuelPlaces.luau
// one place = [x, y, z, yaw]: the camera of the film stands in the direction yaw, the two players left and right of it.
const fs = require("fs"), path = require("path");
const data = path.join(__dirname, "../game/data"), read = (n) => JSON.parse(fs.readFileSync(path.join(data, n), "utf8"));
const S = read("Solids.json"), FREE = 25, STEP = 14, APART = 38;
const flatKinds = (k) => /^(Flower|Lily|Mushroom)/.test(k);
function world(w) {
  const W = read(`World${w}.json`), boxes = [], cells = new Map(), C = 40;
  for (const p of W.props) {
    const kind = W.kinds[p[0] - 1]; if (flatKinds(kind)) continue;
    const a = p[4] * Math.PI / 180, c = Math.cos(a), s = Math.sin(a), sc = [p[5], p[6], p[7]].map((v) => v || 1), list = S[kind];
    if (!list || !list.length) { const big = /^(Mount|Cave)/.test(kind) ? 9 : /Tree|Pine|Oak|Palm|Spire/.test(kind) ? 5 : 3; boxes.push({ x: p[1], z: p[3], y0: p[2] - 2, y1: p[2] + big * 4 * sc[1], r: big * Math.max(sc[0], sc[2]) }); continue; }
    for (const q of list) {
      let lo = [1e9, 1e9, 1e9], hi = [-1e9, -1e9, -1e9];
      for (let i = 0; i < 8; i++) {
        const e = [(i & 1 ? .5 : -.5) * q[4], (i & 2 ? .5 : -.5) * q[5], (i & 4 ? .5 : -.5) * q[6]];
        for (let j = 0; j < 3; j++) { const v = (q[1 + j] + q[7 + 3 * j] * e[0] + q[8 + 3 * j] * e[1] + q[9 + 3 * j] * e[2]) * sc[j]; lo[j] = Math.min(lo[j], v); hi[j] = Math.max(hi[j], v); }
      }
      boxes.push({ x: p[1], z: p[3], c, s, lo, hi, y0: p[2] + lo[1], y1: p[2] + hi[1], r: Math.hypot(Math.max(-lo[0], hi[0]), Math.max(-lo[2], hi[2])) });
    }
  }
  const gap = (b, x, z) => { const dx = x - b.x, dz = z - b.z; if (!b.lo) return Math.hypot(dx, dz) - b.r; const u = dx * b.c - dz * b.s, v = dx * b.s + dz * b.c; return Math.hypot(Math.max(b.lo[0] - u, 0, u - b.hi[0]), Math.max(b.lo[2] - v, 0, v - b.hi[2])); };
  const tris = new Map();
  for (const f of W.floors) for (let i = 0; i < f[3].length; i += 6) { // floor triangles by cells of 40 studs
    const t = f[3].slice(i, i + 6), o = { t, h: f[1] };
    const x0 = Math.min(t[0], t[2], t[4]), x1 = Math.max(t[0], t[2], t[4]), z0 = Math.min(t[1], t[3], t[5]), z1 = Math.max(t[1], t[3], t[5]);
    for (let a = Math.floor(x0 / C); a <= Math.floor(x1 / C); a++) for (let b = Math.floor(z0 / C); b <= Math.floor(z1 / C); b++) { const k = a + "," + b; if (!tris.has(k)) tris.set(k, []); tris.get(k).push(o); }
  }
  const ground = (x, y) => { let h = null; for (const { t, h: k } of tris.get(Math.floor(x / C) + "," + Math.floor(y / C)) || []) {
    const [ax, ay, bx, by, cx, cy] = t, d = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy); if (Math.abs(d) < 1e-9) continue;
    const u = ((by - cy) * (x - cx) + (cx - bx) * (y - cy)) / d, v = ((cy - ay) * (x - cx) + (ax - cx) * (y - cy)) / d;
    if (u >= 0 && v >= 0 && u + v <= 1 && (h === null || k > h)) h = k; } return h; };
  const br = W.br.map((b) => [b[1], b[3]]), away = [...W.eggs.map((e) => [e[1], e[3], 52]), ...W.pens.map((e) => [e[0], e[2], 62])];
  const found = [];
  for (let x = -1230; x <= 1230; x += STEP) for (let z = -1230; z <= 1230; z += STEP) {
    const h = ground(x, z); if (h === null) continue;
    if (br.some((p) => Math.hypot(p[0] - x, p[1] - z) < 24) || away.some((p) => Math.hypot(p[0] - x, p[1] - z) < p[2])) continue;
    const close = boxes.filter((b) => Math.abs(b.x - x) < 75 + b.r && Math.abs(b.z - z) < 75 + b.r && b.y1 > h + .8 && b.y0 < h + 40);
    if (close.some((b) => gap(b, x, z) < FREE)) continue;
    let flat = true; for (let a = 0; a < 12 && flat; a++) for (const q of [9, 18, 26]) { const k = ground(x + Math.cos(a * Math.PI / 6) * q, z + Math.sin(a * Math.PI / 6) * q); if (k === null || Math.abs(k - h) > .6) { flat = false; break; } }
    if (!flat) continue;
    let best = null; // the side with the freest view for the camera
    for (let i = 0; i < 12; i++) {
      const yaw = i * Math.PI / 6; let n = 0;
      for (const side of [-.6, -.3, 0, .3, .6]) for (const d of [30, 40, 50, 60]) {
        const px = x + Math.sin(yaw + side) * d, pz = z + Math.cos(yaw + side) * d, py = h + 4 + d * .24;
        for (const b of close) if (py > b.y0 - 2 && py < b.y1 + 2 && gap(b, px, pz) < 3) n += side === 0 ? 2 : 1;
        const g = ground(px, pz); if (g !== null && g > py - 2) n += 2;
      }
      if (!best || n < best[0]) best = [n, yaw];
    }
    if (best[0] <= 3) found.push([best[0], x, h, z, best[1]]);
  }
  found.sort((a, b) => a[0] - b[0]);
  const got = []; for (const f of found) if (got.every((g) => Math.hypot(g[0] - f[1], g[2] - f[3]) > APART)) got.push([f[1], +f[2].toFixed(2), f[3], +f[4].toFixed(2)]);
  return got;
}
if (process.argv[2] === "join") { const all = [1, 2, 3, 4, 5].map((w) => JSON.parse(fs.readFileSync(`${process.argv[3]}/d${w}.json`, "utf8"))); const out = path.join(__dirname, "../game/src/server/DuelPlaces.luau"), old = fs.readFileSync(out, "utf8"); // only the list in the middle is new
  const from = old.indexOf("= {\n") + 4, to = old.indexOf("\n}", from);
  const list = all.map((a) => `\t"${a.map((p) => [p[0], +p[1].toFixed(1), p[2], Math.round(p[3] / Math.PI * 6)].join(" ")).join(",")}",`).join("\n");
  fs.writeFileSync(out, old.slice(0, from) + list + old.slice(to)); console.log(all.map((a) => a.length)); }
else { const w = +process.argv[2]; const g = world(w); fs.writeFileSync(`${process.argv[3]}/d${w}.json`, JSON.stringify(g)); console.log("world", w, g.length, "places, near the spawn:", g.map((p) => Math.round(Math.hypot(p[0], p[2]))).sort((a, b) => a - b).slice(0, 6).join(" ")); }
