const fs = require('fs');
const b = fs.readFileSync(process.argv[2] || 'map/now/war3map.wpm');
const W = b.readUInt32LE(8), grid = b.subarray(16);
const at = (x, y) => grid[Math.floor((y + 10240) / 32) * W + Math.floor((x + 10240) / 32)];
for (let y = -512; y >= -7168; y -= 192)
  console.log(String(y).padStart(6), Array.from({ length: 30 }, (_, i) => { const v = at(-7360 + i * 64, y); return v & 2 ? (v & 64 ? '.' : '#') : ' '; }).join('').replace(/ /g, '_'));
