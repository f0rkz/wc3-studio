const fs = require('fs');
const doo = Buffer.from(fs.readFileSync('map/now/war3map.doo'));
const p = doo.indexOf('YOss');
if (p < 0 || doo.indexOf('YOss', p + 40) >= 0 || doo.readFloatLE(p + 12) !== -4700) throw new Error('statue not as expected');
doo.writeFloatLE(-9800, p + 8); doo.writeFloatLE(9800, p + 12);
fs.writeFileSync('map/opt.doo', doo);
const w = Buffer.from(fs.readFileSync('map/now/war3map.wpm'));
const W = w.readUInt32LE(8), cell = (x, y) => 16 + Math.floor((y + 10240) / 32) * W + Math.floor((x + 10240) / 32);
let n = 0;
for (let y = -4768; y < -4576; y += 32) for (let x = -128; x < 128; x += 32) {
  const c = cell(x, y), open = w[cell(-224, y)];
  if (w[c] !== open) { w[c] = open; n++; }
}
fs.writeFileSync('map/opt.wpm', w);
console.log('statue moved, cells cleared', n);
