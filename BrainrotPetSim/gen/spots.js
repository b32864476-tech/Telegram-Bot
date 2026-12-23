// node gen/spots.js : three free round places in every zone for the boss of the world -> "spots" in game/data/Foes.json.
// Level ground, nothing solid closer than FREE studs (measured to the edge of every collision box, not to its middle), away from enemies and eggs.
const fs = require("fs"), path = require("path");
const data = path.join(__dirname, "../game/data"), read = (n) => JSON.parse(fs.readFileSync(path.join(data, n), "utf8"));
const S = read("Solids.json"), foes = read("Foes.json"), FREE = 21;
const round = (k) => k.startsWith("Mount") ? 7 : k.startsWith("Cave") ? 7 : /Tree|Pine|Oak|Palm|Spire/.test(k) ? 3.5 : 3;
const soft = (k) => /^(Flower|Lily|Crystal|Bush|Mushroom)/.test(k);
const report = [];
const out = [1, 2, 3, 4, 5].map((w) => {
  const W = read(`World${w}.json`), boxes = [], tris = [];
  for (const p of W.props) {
    const kind = W.kinds[p[0] - 1]; if (soft(kind)) continue;
    const a = p[4] * Math.PI / 180, c = Math.cos(a), s = Math.sin(a), sc = [p[5], p[6], p[7]].map((v) => v || 1), list = S[kind];
    if (!list || !list.length) { boxes.push({ kind, x: p[1], z: p[3], r: round(kind) * Math.max(sc[0], sc[2]) }); continue; }
    for (const q of list) {
      if ((q[2] - q[5]) * sc[1] > 40) continue;
      let lo = [1e9, 1e9], hi = [-1e9, -1e9]; // the footprint in the axes of the model, turned with it
      for (let i = 0; i < 8; i++) {
        const e = [(i & 1 ? .5 : -.5) * q[4], (i & 2 ? .5 : -.5) * q[5], (i & 4 ? .5 : -.5) * q[6]];
        const x = (q[1] + q[7] * e[0] + q[8] * e[1] + q[9] * e[2]) * sc[0], z = (q[3] + q[13] * e[0] + q[14] * e[1] + q[15] * e[2]) * sc[2];
        lo = [Math.min(lo[0], x), Math.min(lo[1], z)]; hi = [Math.max(hi[0], x), Math.max(hi[1], z)];
      }
      boxes.push({ kind, x: p[1], z: p[3], c, s, lo, hi });
    }
  }
  const gap = (b, x, z) => {
    const dx = x - b.x, dz = z - b.z; if (b.r) return Math.hypot(dx, dz) - b.r;
    const u = dx * b.c - dz * b.s, v = dx * b.s + dz * b.c;
    return Math.hypot(Math.max(b.lo[0] - u, 0, u - b.hi[0]), Math.max(b.lo[1] - v, 0, v - b.hi[1]));
  };
  const clear = (x, z) => boxes.reduce((m, b) => { const g = gap(b, x, z); return g < m[0] ? [g, b.kind] : m; }, [1e9, ""]);
  for (const f of W.floors) for (let i = 0; i < f[3].length; i += 6) tris.push([f[3].slice(i, i + 6), f[1]]);
  const ground = (x, y) => { let h = null; for (const [t, k] of tris) {
    const [ax, ay, bx, by, cx, cy] = t, d = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy); if (Math.abs(d) < 1e-9) continue;
    const u = ((by - cy) * (x - cx) + (cx - bx) * (y - cy)) / d, v = ((cy - ay) * (x - cx) + (ax - cx) * (y - cy)) / d;
    if (u >= 0 && v >= 0 && u + v <= 1 && (h === null || k > h)) h = k; } return h; };
  foes.spots[w - 1].forEach((z, i) => z.forEach((p) => { const g = clear(p[0], p[2]); if (g[0] < FREE) report.push(`world ${w} zone ${i + 1} ${p[0]},${p[2]}: ${g[1]} only ${g[0].toFixed(1)} away`); }));
  const away = [...W.eggs.map((e) => [e[1], e[3], 105]), ...W.pens.map((e) => [e[0], e[2], 60]), [W.spawn[0], W.spawn[2], 150]]; // its big attacks reach 80 studs: nobody is stunned while he opens an egg
  return [1, 2, 3, 4].map((zone) => {
    const m = W.br.filter((b) => b[5] === zone).map((b) => [b[1], b[3]]), xs = m.map((p) => p[0]), zs = m.map((p) => p[1]), found = [];
    for (let x = Math.min(...xs); x < Math.max(...xs); x += 11) for (let z = Math.min(...zs); z < Math.max(...zs); z += 11) {
      const near = Math.min(...m.map((p) => Math.hypot(p[0] - x, p[1] - z))); if (near > 80 || near < 14) continue;
      if (away.some((p) => Math.hypot(p[0] - x, p[1] - z) < p[2])) continue;
      if (boxes.some((b) => Math.abs(b.x - x) < 90 && Math.abs(b.z - z) < 90 && gap(b, x, z) < FREE)) continue;
      const g = clear(x, z)[0];
      const egg = W.eggs.find((e) => e[0] === zone) || [0, x, 0, z];
      found.push([Math.min(g, 30) * 12 - Math.hypot(egg[1] - x, egg[3] - z) / 4, x, z]); // free, but not at the end of the world
    }
    found.sort((a, b) => b[0] - a[0]);
    const got = [];
    for (const [, x, z] of found) { // the ground is slow to look up: only for the best ones
      if (got.some((g) => Math.hypot(g[0] - x, g[2] - z) < 90)) continue;
      const h = ground(x, z); if (h === null) continue;
      let flat = true; for (let a = 0; a < 8 && flat; a++) for (const q of [10, 20]) { const k = ground(x + Math.cos(a * Math.PI / 4) * q, z + Math.sin(a * Math.PI / 4) * q); if (k === null || Math.abs(k - h) > .6) flat = false; }
      if (flat) got.push([+x.toFixed(1), +h.toFixed(2), +z.toFixed(1)]);
      if (got.length === 3) break;
    }
    console.log("world", w, "zone", zone, found.length, "free:", got.map((g) => g[0] + "," + g[2] + " (" + clear(g[0], g[2])[0].toFixed(0) + ")").join("  "));
    if (!got.length) throw new Error("no place"); return got;
  });
});
console.log(report.length ? "were wrong:\n" + report.join("\n") : "all old places were free");
if (process.argv[2] === "write") { foes.spots = out; fs.writeFileSync(path.join(data, "Foes.json"), JSON.stringify(foes)); console.log("written"); }
