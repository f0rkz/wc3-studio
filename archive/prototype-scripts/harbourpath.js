// How wide a unit can walk from the harbour spawn to the harbour gate (half width in 32-unit cells).
const fs = require('fs');
for (const file of ['map/now/war3map.wpm', 'map/wide.wpm']) {
  const b = fs.readFileSync(file), W = b.readUInt32LE(8), H = b.readUInt32LE(12), g = b.subarray(16);
  const cell = (x, y) => [Math.floor((x + 10240) / 32), Math.floor((y + 10240) / 32)];
  const widest = [1, 2, 3, 4, 5, 6, 7, 8].filter(r => {
    const open = (i, j) => { for (let a = -r; a <= r; a++) for (let c = -r; c <= r; c++) if (g[(j + c) * W + i + a] & 2) return false; return true; };
    const s = cell(-6368, -6100), t = cell(-6368, -1856), seen = new Uint8Array(W * H), q = [s];
    seen[s[1] * W + s[0]] = 1;
    for (let k = 0; k < q.length; k++) {
      const [i, j] = q[k];
      if (Math.abs(i - t[0]) <= 4 && Math.abs(j - t[1]) <= 4) return true;
      for (const [x, y] of [[i+1,j],[i-1,j],[i,j+1],[i,j-1]])
        if (x < Math.floor((-6000 + 10240) / 32) && x > 9 && y > 9 && x < W - 9 && y < H - 9 && !seen[y * W + x] && open(x, y)) { seen[y * W + x] = 1; q.push([x, y]); }
    }
    return false;
  });
  console.log(file, 'narrowest passage on the best route: about', (Math.max(0, ...widest) * 2 + 1) * 32, 'units');
}
