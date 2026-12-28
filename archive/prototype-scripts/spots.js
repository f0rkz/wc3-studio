const fs = require('fs');
const b = fs.readFileSync('map/now/war3map.wpm');
const W = b.readUInt32LE(8), grid = b.subarray(16);
const at = (x, y) => grid[Math.floor((y + 10240) / 32) * W + Math.floor((x + 10240) / 32)];
const clear = (x, y, r) => { for (let a = -r; a <= r; a += 32) for (let c = -r; c <= r; c += 32) if (at(x + a, y + c) & 2) return false; return true; };
const doo = fs.readFileSync('map/now/war3map.doo');
let p = doo.indexOf('YOss'); console.log('statue records', p >= 0, doo.indexOf('YOss', p + 40), 'xy', doo.readFloatLE(p + 8), doo.readFloatLE(p + 12));
for (let y = -4384; y >= -5024; y -= 64) console.log(String(y).padStart(6), [...Array(17)].map((_, i) => at(-512 + i * 64, y) & 2 ? '#' : '.').join(''));
const homes = JSON.parse(fs.readFileSync('map/homes.list.json'));
const avoid = [[-512,-4960],[-256,-4700],[-5560,-2208],[-5300,-2208],[5560,-928],[5300,-928],
  [-576,-5440],[704,-5440],[-6080,-2496],[-6080,-1216],[5984,-1216],[6080,64],[-960,-4544],[960,-4544],[-480,-1000],[480,-1000]];
for (const [name, gx, gy, ix, iy] of [['south',64,-5440,-840,-4990], ['harbour',-6080,-1856,-5630,-950], ['east',6080,-576,5630,330]]) {
  let best;
  for (let x = ix - 640; x <= ix + 640; x += 32) for (let y = iy - 640; y <= iy + 640; y += 32) {
    if (Math.abs(x) > 5950 || Math.abs(y) > 5300 || !clear(x, y, 160)) continue;
    if (homes.some(h => Math.hypot(x - h[0], y - h[1]) < 330) || avoid.some(a => Math.hypot(x - a[0], y - a[1]) < 330)) continue;
    if (Math.hypot(x - gx, y - gy) < 750) continue;
    const d = Math.hypot(x - ix, y - iy);
    if (!best || d < best.d) best = { x, y, d: Math.round(d), fromGate: Math.round(Math.hypot(x - gx, y - gy)) };
  }
  console.log(name, JSON.stringify(best));
}
