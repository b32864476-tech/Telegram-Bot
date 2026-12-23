// node gen/chat.js : switches TextChatService.ChatVersion in BrainrotPetSim.rbxl to TextChatService. No script may write this property. The place must be closed in Studio.
const fs = require("fs"), path = require("path"), zlib = require("zlib");
const file = path.join(__dirname, "..", "BrainrotPetSim.rbxl"), b = fs.readFileSync(file);
function lz4(s, n) {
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
const out = [b.subarray(0, 32)], kinds = {}; let at = 32, done = 0;
while (at < b.length) {
  const tag = b.toString("latin1", at, at + 4), c = b.readUInt32LE(at + 4), n = b.readUInt32LE(at + 8), end = at + 16 + (c || n);
  let chunk = b.subarray(at, end);
  if (tag === "INST" || tag === "PROP") {
    const raw = b.subarray(at + 16, end), d = c === 0 ? Buffer.from(raw) : raw.readUInt32LE(0) === 0xfd2fb528 ? zlib.zstdDecompressSync(raw) : lz4(raw, n);
    const id = d.readUInt32LE(0), l = d.readUInt32LE(4), word = d.toString("utf8", 8, 8 + l);
    if (tag === "INST") kinds[id] = word;
    else if (kinds[id] === "TextChatService" && word === "ChatVersion") {
      if (d[8 + l] !== 0x12 || d.length !== 13 + l) throw new Error("unexpected property");
      console.log("was", d.readUInt32BE(9 + l)); d.writeUInt32BE(1, 9 + l);
      const head = Buffer.from(b.subarray(at, at + 16)); head.writeUInt32LE(0, 4); head.writeUInt32LE(d.length, 8);
      chunk = Buffer.concat([head, d]); done++;
    }
  }
  out.push(chunk); at = end;
  if (tag.startsWith("END")) { out.push(b.subarray(at)); break; }
}
if (done !== 1) throw new Error("ChatVersion found " + done + " times");
fs.writeFileSync(file, Buffer.concat(out)); console.log("switched");
