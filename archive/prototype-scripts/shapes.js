const fs = require('fs');
for (const n of [2, 4]) {
  const b = fs.readFileSync(`paths/war3.w3mod__pathtextures__stonewall${n}path.tga`);
  const w = b.readUInt16LE(12), h = b.readUInt16LE(14), bpp = b[16] / 8, top = b[17] & 0x20;
  console.log('stonewall' + n, 'type', b[2]);
  for (let row = 0; row < h; row++) {             // printed north first
    const y = top ? row : h - 1 - row; let s = '';
    for (let x = 0; x < w; x++) s += b[18 + b[0] + (y * w + x) * bpp + 2] > 127 ? '#' : '.';
    console.log(s);
  }
}
eval(fs.readFileSync('catalog.js', 'utf8').match(/const read = [\s\S]*?\n}\n(?=const all)/)[0].replace(/^const read/, 'var read'));
const by = {};
for (const o of slk('war3.w3mod__doodads__doodads.slk'))
  if (/^YS(\d\d|b)/.test(o.doodID)) (by[o.pathTex.split('\\').pop()] ??= []).push(o.doodID);
console.log(by);
