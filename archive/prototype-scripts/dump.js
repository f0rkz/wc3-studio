const fs = require('fs');
for (const [f, tail] of [['war3mapUnits.doo', 0], ['war3map.doo', 8]]) {
  const b = fs.readFileSync('map/sample/' + f);
  const starts = f.includes('Units') ? [16, b.indexOf('hfoo')] : [16];
  starts.forEach((s, i) => {
    const r = b.subarray(s, starts[i + 1] ?? b.length - tail);
    console.log(f, r.toString('latin1', 0, 4), 'len', r.length,
      'xyz', [8, 12, 16].map(o => r.readFloatLE(o).toFixed(1)).join(' '),
      'angle', r.readFloatLE(20).toFixed(3));
    for (let o = 36; o < r.length; o += 16)
      console.log('  ', String(o).padStart(3), r.subarray(o, o + 16).toString('hex').match(/../g).join(' '));
  });
}
