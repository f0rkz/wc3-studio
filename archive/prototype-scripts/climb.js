// With every gate blocked, can a unit still get between levels? If so, where does it climb?
const fs = require('fs');
const b = fs.readFileSync('map/wide.wpm'), W = b.readUInt32LE(8), H = b.readUInt32LE(12), g = Buffer.from(b.subarray(16));
const cell = (x, y) => [Math.floor((x + 10240) / 32), Math.floor((y + 10240) / 32)];
const block = (x, y, hw, hh) => { for (let a = x - hw; a < x + hw; a += 32) for (let c = y - hh; c < y + hh; c += 32) { const [i, j] = cell(a, c); g[j * W + i] |= 2; } };
block(64, -5440, 384, 96); block(-6080, -1856, 96, 384); block(6080, -576, 96, 384);
block(1856, 704, 448, 96); block(-960, 3136, 448, 96);
const open = (i, j) => { for (let a = -1; a <= 1; a++) for (let c = -1; c <= 1; c++) if (g[(j + c) * W + i + a] & 2) return false; return true; };
for (const [name, from, to] of [['outside -> lower city', [0, -8200], [0, -3900]], ['lower -> upper city', [0, -3900], [0, 2304]], ['upper -> citadel', [0, 2304], [-960, 3900]]]) {
  const s = cell(...from), t = cell(...to), prev = new Int32Array(W * H).fill(-1), q = [s[1] * W + s[0]];
  prev[q[0]] = q[0]; let hit = -1;
  for (let k = 0; k < q.length && hit < 0; k++) {
    const i = q[k] % W, j = q[k] / W | 0;
    if (Math.abs(i - t[0]) <= 3 && Math.abs(j - t[1]) <= 3) hit = q[k];
    for (const [x, y] of [[i+1,j],[i-1,j],[i,j+1],[i,j-1]])
      if (x > 2 && y > 2 && x < W - 3 && y < H - 3 && prev[y * W + x] < 0 && open(x, y)) { prev[y * W + x] = q[k]; q.push(y * W + x); }
  }
  if (hit < 0) { console.log(name, ': sealed'); continue; }
  const path = []; for (let c = hit; prev[c] !== c; c = prev[c]) path.push([(c % W) * 32 - 10240, (c / W | 0) * 32 - 10240]);
  path.reverse();
  console.log(name, ': OPEN, path points', path.filter((_, i) => i % 24 === 0).map(p => p.join()).join('  '));
}
const { TerrainTranslator: T } = require('wc3maptranslator');
const j3 = T.warToJson(fs.readFileSync('map/wide.w3e')).json, P = j3.map.width + 1, off = j3.map.offset;
const L = (x, y) => { const n = ((-y - off.y) / 128) * P + (x - off.x) / 128; return j3.layerHeight[n] + (j3.flags[n] & 0x40 ? 'r' : ''); };
for (const [name, x0, y] of [['north wall', 224, 5440], ['upper south edge', 96, 512], ['citadel south edge', -128, 2944]]) {
  console.log('--', name, 'layers, west to east');
  for (let dy = 384; dy >= -256; dy -= 128)
    console.log(String(y + dy).padStart(6), Array.from({ length: 9 }, (_, i) => L(Math.round(x0 / 128) * 128 + (i - 4) * 128, y + dy).padEnd(3)).join(''));
  console.log('   walkable cells');
  for (let dy = 320; dy >= -256; dy -= 64)
    console.log(String(y + dy).padStart(6), Array.from({ length: 33 }, (_, i) => { const [a, c] = cell(x0 + (i - 16) * 32, y + dy); return g[c * W + a] & 2 ? '#' : '.'; }).join(''));
}
