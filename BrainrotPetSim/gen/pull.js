// node gen/pull.js [--check] : takes the scripts out of BrainrotPetSim.rbxl (after a save in Roblox Studio) and writes them into game/src.
// Studio is where the scripts are edited, so the files always become exactly what was tested there. --check only lists the differences.
const fs = require("fs"), path = require("path"), zlib = require("zlib");
const here = path.join(__dirname, ".."), check = process.argv.includes("--check");
const b = fs.readFileSync(path.join(here, "BrainrotPetSim.rbxl"));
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
const kinds = {}, name = {}, source = {}, parent = {};
let at = 32;
while (at < b.length) {
  const tag = b.toString("latin1", at, at + 4), c = b.readUInt32LE(at + 4), n = b.readUInt32LE(at + 8);
  const raw = b.subarray(at + 16, at + 16 + (c || n)); at += 16 + (c || n);
  if (tag.startsWith("END")) break;
  if (tag !== "INST" && tag !== "PROP" && tag !== "PRNT") continue;
  const d = c === 0 ? raw : raw.readUInt32LE(0) === 0xfd2fb528 ? zlib.zstdDecompressSync(raw) : lz4(raw, n);
  if (tag === "INST") { const id = d.readUInt32LE(0), l = d.readUInt32LE(4), k = d.readUInt32LE(9 + l); kinds[id] = { cls: d.toString("utf8", 8, 8 + l), ids: refs(d, 13 + l, k) }; }
  else if (tag === "PROP") {
    const id = d.readUInt32LE(0), l = d.readUInt32LE(4), prop = d.toString("utf8", 8, 8 + l), k = kinds[id];
    if ((prop === "Name" || (prop === "Source" && k.cls.endsWith("Script"))) && d[8 + l] === 1) {
      let p = 9 + l;
      for (const r of k.ids) { const m = d.readUInt32LE(p); (prop === "Name" ? name : source)[r] = d.toString("utf8", p + 4, p + 4 + m); p += 4 + m; }
    }
  } else { const k = d.readUInt32LE(1), a = refs(d, 5, k), q = refs(d, 5 + 4 * k, k); a.forEach((r, i) => { parent[r] = q[i]; }); }
}
const full = (r) => { const o = []; for (; r !== undefined && r !== -1; r = parent[r]) o.unshift(name[r]); return o.join("."); };
const have = {};
for (const r of Object.keys(source)) have[full(+r)] = source[r];
const roots = { first: ["ReplicatedFirst.First"], server: ["ServerScriptService.Game.Server"], client: ["StarterPlayer.StarterPlayerScripts.Game.Client"], shared: ["ServerScriptService.Game.Shared", "StarterPlayer.StarterPlayerScripts.Game.Shared"] };
let seen = 0, changed = 0, bad = 0; const used = new Set();
(function walk(dir) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const f = path.join(dir, e.name);
    if (e.isDirectory()) { walk(f); continue; }
    if (!f.endsWith(".luau")) continue;
    const rel = path.relative(path.join(here, "game/src"), f).split(path.sep), top = rel.shift();
    const tail = rel.join(".").replace(/(\.client|\.server)?\.luau$/, "");
    const got = (roots[top] || []).map((x) => { used.add(x + "." + tail); return have[x + "." + tail]; });
    seen++;
    if (!got.length || got.some((x) => x === undefined)) { console.log("NOT IN THE PLACE", f); bad++; continue; }
    if (got.some((x) => x !== got[0])) { console.log("SHARED COPIES DIFFER", f); bad++; continue; }
    if (fs.readFileSync(f, "utf8") !== got[0]) { changed++; console.log(check ? "differs" : "written", path.relative(here, f)); if (!check) fs.writeFileSync(f, got[0]); }
  }
})(path.join(here, "game/src"));
for (const k of Object.keys(have)) if (Object.values(roots).flat().some((x) => k.startsWith(x + ".")) && !used.has(k)) { console.log("ONLY IN THE PLACE", k); bad++; }
console.log(seen + " files, " + changed + (check ? " differ" : " written") + ", " + bad + " problems");
process.exit(bad ? 1 : 0);
