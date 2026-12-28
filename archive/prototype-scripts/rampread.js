const fs = require('fs');
const { TerrainTranslator: T } = require('wc3maptranslator');
const j = T.warToJson(fs.readFileSync('map/ramp-saved/war3map.w3e')).json;
const w = j.map.width + 1;
const at = (x, y) => Math.round((-y - j.map.offset.y) / 128) * w + Math.round((x - j.map.offset.x) / 128);
for (let i = 0; i < 5; i++) {
  const cx = -4096 + i * 2048;
  console.log('--- ' + 'ABCDE'[i] + '   (layer, * = ramp flag)   x from ' + (cx - 640) + ' to ' + (cx + 640));
  for (let y = 512; y >= -512; y -= 128) {
    let s = String(y).padStart(5) + ' ';
    for (let x = cx - 640; x <= cx + 640; x += 128) s += ' ' + j.layerHeight[at(x, y)] + (j.flags[at(x, y)] & 64 ? '*' : '.');
    console.log(s);
  }
}
let other = 0;
const flagged = j.flags.map((f, n) => (f & 64 ? n : -1)).filter(n => n >= 0);
for (const n of flagged) { const x = j.map.offset.x + (n % w) * 128, y = -(j.map.offset.y + Math.floor(n / w) * 128);
  if (y > 640 || y < -640) other++; }
console.log('ramp points', flagged.length, 'far from the south edges', other);
