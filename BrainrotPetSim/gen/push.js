// node gen/push.js client/PetPower.luau ... : the other way than pull.js: writes files of game/src into the scripts of BrainrotPetSim.rbxl. For long scripts that are too big
// to be typed into Studio. Save and close the place in Studio first, open it again afterwards.
const fs = require("fs"), path = require("path"), zlib = require("zlib");
const here = path.join(__dirname, "..");
const file = path.join(here, "BrainrotPetSim.rbxl"), b = fs.readFileSync(file);
function lz4(s, n) { // one raw LZ4 block
  const o = Buffer.alloc(n); let i = 0, p = 0;
  while (i < s.length) {
    const t = s[i++]; let l = t >> 4;
    if (l === 15) { let x; do { x = s[i++]; l += x; } while (x === 255); }
    s.copy(o, p, i, i + l); i += l; p += l;
    if (i >= s.length) break;
    const d = s[i] | (s[i + 1] << 8); i += 2; let m = (t & 15) + 4;
    if ((t & 15) === 15) { let x; do { x = s[i++]; m += x; } while (x === 255); }
    for (let k = 0; k < m; k++, p++) o[p] = o[p - d];
  }
  return o;
}
const refs = (d, at, n) => { const out = []; let v = 0; for (let i = 0; i < n; i++) { const u = ((d[at + i] << 24) | (d[at + n + i] << 16) | (d[at + 2 * n + i] << 8) | d[at + 3 * n + i]) >>> 0; v += (u >>> 1) ^ -(u & 1); out.push(v); } return out; };
function read(patch) { // patch: { referent: new source }; returns the new file
  const out = [b.subarray(0, 32)];
  const kinds = {}, name = {}, parent = {}, ids = []; let at = 32, done = 0;
  while (at < b.length) {
    const tag = b.toString("latin1", at, at + 4), c = b.readUInt32LE(at + 4), n = b.readUInt32LE(at + 8), end = at + 16 + (c || n), raw = b.subarray(at + 16, end);
    let chunk = b.subarray(at, end); at = end;
    if (tag.startsWith("END")) { out.push(chunk, b.subarray(at)); break; }
    if (tag === "INST" || tag === "PROP" || tag === "PRNT") {
      const d = c === 0 ? raw : raw.readUInt32LE(0) === 0xfd2fb528 ? zlib.zstdDecompressSync(raw) : lz4(raw, n);
      const id = d.readUInt32LE(0), l = d.readUInt32LE(4);
      if (tag === "INST") kinds[id] = { cls: d.toString("utf8", 8, 8 + l), ids: refs(d, 13 + l, d.readUInt32LE(9 + l)) };
      else if (tag === "PRNT") { const k = d.readUInt32LE(1), a = refs(d, 5, k), q = refs(d, 5 + 4 * k, k); a.forEach((r, i) => { parent[r] = q[i]; }); }
      else {
        const prop = d.toString("utf8", 8, 8 + l), k = kinds[id], src = prop === "Source" && k.cls.endsWith("Script");
        if ((prop === "Name" || src) && d[8 + l] === 1) {
          let p = 9 + l, hit = false; const parts = [d.subarray(0, p)];
          for (const r of k.ids) {
            const m = d.readUInt32LE(p); let v = d.subarray(p + 4, p + 4 + m); p += 4 + m;
            if (prop === "Name") name[r] = v.toString("utf8"); else { ids.push(r); if (patch && patch[r] !== undefined) { v = Buffer.from(patch[r], "utf8"); hit = true; done++; } }
            const s = Buffer.alloc(4); s.writeUInt32LE(v.length); parts.push(s, v);
          }
          if (hit) { const e = Buffer.concat(parts), head = Buffer.from(b.subarray(at - (16 + (c || n)), at - (c || n))); head.writeUInt32LE(0, 4); head.writeUInt32LE(e.length, 8); chunk = Buffer.concat([head, e]); }
        }
      }
    }
    out.push(chunk);
  }
  return { out: Buffer.concat(out), name, parent, ids, done };
}
const info = read();
const full = (r) => { const o = []; for (; r !== undefined && r !== -1; r = info.parent[r]) o.unshift(info.name[r]); return o.join("."); };
const roots = { first: ["ReplicatedFirst.First"], server: ["ServerScriptService.Game.Server"], client: ["StarterPlayer.StarterPlayerScripts.Game.Client"], shared: ["ServerScriptService.Game.Shared", "StarterPlayer.StarterPlayerScripts.Game.Shared"] };
const patch = {};
for (const rel of process.argv.slice(2)) {
  const text = fs.readFileSync(path.join(here, "game/src", rel), "utf8"), way = rel.split("/"), top = way.shift(), tail = way.join(".").replace(/(\.client|\.server)?\.luau$/, "");
  for (const x of roots[top]) { const r = info.ids.filter((q) => full(q) === x + "." + tail); if (r.length !== 1) throw new Error("not found: " + x + "." + tail); patch[r[0]] = text; }
}
const res = read(patch);
if (res.done !== Object.keys(patch).length) throw new Error("wrote " + res.done);
fs.writeFileSync(file, res.out); console.log("written into the place:", res.done);
