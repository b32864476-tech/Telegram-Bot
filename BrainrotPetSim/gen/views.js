// node gen/views.js : the pictures behind the pets. gen/view/worlds/1..5.jpg are real shots of the five worlds (without interface);
// every one is cut to a square, made 256 x 256 with 256 colours, packed with zstd -> game/src/client/Views.luau (read by Sky.scene)
const fs = require("fs"), path = require("path"), zlib = require("zlib"), os = require("os"), { execFileSync } = require("child_process");
const N = 256, dir = path.join(__dirname, "view/worlds"), LEFT = [330, 290, 240, 240, 270]; // left edge of the square in every shot
const LIFT = [1.06, 1.15, 1.03, 1.2, 1]; // a little lighter: the cards are small
const HAZE = [[214, 240, 255, 0.24], [150, 120, 255, 0.16], [236, 248, 255, 0.2], [255, 150, 90, 0.14], [255, 246, 238, 0.12]]; // and a little haze, so that the pet stands out
function shot(w) {
  const bmp = path.join(os.tmpdir(), `view${w}.bmp`); execFileSync("sips", ["-s", "format", "bmp", path.join(dir, w + ".jpg"), "--out", bmp], { stdio: "ignore" });
  const b = fs.readFileSync(bmp), at = b.readUInt32LE(10), W = b.readInt32LE(18), h = b.readInt32LE(22), H = Math.abs(h), k = b.readUInt16LE(28) / 8, row = Math.ceil(W * k / 4) * 4; fs.unlinkSync(bmp);
  const out = new Float64Array(N * N * 3), q = H / N;
  for (let y = 0; y < N; y++) for (let x = 0; x < N; x++) { // mean of the pixels under one new pixel
    const s = [0, 0, 0]; let n = 0;
    for (let v = Math.floor(y * q); v < (y + 1) * q && v < H; v++) for (let u = Math.floor(x * q); u < (x + 1) * q; u++) {
      const r = h > 0 ? H - 1 - v : v, p = at + r * row + Math.min(W - 1, u + LEFT[w - 1]) * k; s[0] += b[p + 2]; s[1] += b[p + 1]; s[2] += b[p]; n++;
    }
    for (let c = 0; c < 3; c++) out[(y * N + x) * 3 + c] = (() => { const v = Math.min(255, s[c] / n * LIFT[w - 1]), h = HAZE[w - 1]; return v + (h[c] - v) * h[3]; })();
  }
  return out;
}
function palette(d) { // median cut
  let boxes = [Array.from({ length: N * N }, (_, i) => i)];
  const wide = (b) => { let best = [0, 0]; for (let c = 0; c < 3; c++) { let a = 255, z = 0; for (const i of b) { const v = d[i * 3 + c]; if (v < a) a = v; if (v > z) z = v; } if (z - a > best[0]) best = [z - a, c]; } return best; };
  let sizes = boxes.map(wide);
  while (boxes.length < 256) {
    let m = 0; for (let i = 1; i < boxes.length; i++) if (sizes[i][0] * Math.cbrt(boxes[i].length) > sizes[m][0] * Math.cbrt(boxes[m].length)) m = i;
    const c = sizes[m][1], b = boxes[m].sort((p, q) => d[p * 3 + c] - d[q * 3 + c]), h = b.length >> 1, two = [b.slice(0, h), b.slice(h)];
    boxes.splice(m, 1, ...two); sizes.splice(m, 1, ...two.map(wide));
  }
  const pal = boxes.map((b) => [0, 1, 2].map((c) => Math.round(b.reduce((s, i) => s + d[i * 3 + c], 0) / b.length)));
  pal.sort((a, b) => (a[0] * 3 + a[1] * 6 + a[2]) - (b[0] * 3 + b[1] * 6 + b[2]));
  return pal;
}
const lines = ["-- made by gen/views.js: the five worlds behind the pictures of their pets (256 x 256: 256 colours of 3 bytes, then one byte per pixel; zstd, base64)", "return {"];
for (let w = 1; w <= 5; w++) {
  const d = shot(w), pal = palette(d), out = Buffer.alloc(768 + N * N);
  pal.forEach((p, i) => out.set(p, i * 3));
  for (let i = 0; i < N * N; i++) { let best = 1e9, k = 0; for (let j = 0; j < 256; j++) { const p = pal[j], e = (p[0] - d[i * 3]) ** 2 + (p[1] - d[i * 3 + 1]) ** 2 + (p[2] - d[i * 3 + 2]) ** 2; if (e < best) { best = e; k = j; } } out[768 + i] = k; }
  const z = zlib.zstdCompressSync(out, { params: { [zlib.constants.ZSTD_c_compressionLevel]: 19 } }).toString("base64");
  lines.push(`\t"${z}",`); console.log(w, z.length);
  if (process.argv[2]) { const h = Buffer.alloc(54); h.write("BM"); h.writeUInt32LE(54 + N * N * 3, 2); h.writeUInt32LE(54, 10); h.writeUInt32LE(40, 14); h.writeInt32LE(N, 18); h.writeInt32LE(-N, 22); h.writeUInt16LE(1, 26); h.writeUInt16LE(24, 28); const px = Buffer.alloc(N * N * 3); for (let i = 0; i < N * N; i++) { const p = pal[out[768 + i]]; px[i * 3] = p[2]; px[i * 3 + 1] = p[1]; px[i * 3 + 2] = p[0]; } fs.writeFileSync(path.join(process.argv[2], `view${w}.bmp`), Buffer.concat([h, px])); }
}
lines.push("}", ""); fs.writeFileSync(path.join(__dirname, "../game/src/client/Views.luau"), lines.join("\n"));
