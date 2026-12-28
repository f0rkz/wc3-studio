// Lays out matching doodads/destructibles in a labelled grid: node sampler.js <mapFilesDir>
const fs = require('fs');
const all = JSON.parse(fs.readFileSync('catalog.json')).filter(o => o.kind !== 'unit');
const want = /fire|flame|smoke|burn|rubble|ruin|crater|scorch|city|wall|gate/i;
const hot = /fire|flame|smoke|burn|rubble|crater|scorch/i;
const picks = all.filter(o => want.test(o.name))
  .sort((a, b) => (hot.test(b.name) - hot.test(a.name)) ||
    (/Y/.test(b.tilesets) - /Y/.test(a.tilesets)) || a.id.localeCompare(b.id))
  .slice(0, 144);
const doo = fs.readFileSync(process.argv[2] + '/war3map.doo');
const template = fs.readFileSync('map/sample/war3map.doo').subarray(16, 90);
const rows = ['row,column,id,kind,name'];
const records = picks.map((o, i) => {
  const col = i % 12, row = Math.floor(i / 12), r = Buffer.from(template);
  r.write(o.id, 0, 'latin1'); r.write(o.id, 36, 'latin1'); r.writeUInt32LE(0, 4);
  r.writeFloatLE(-2640 + col * 480, 8); r.writeFloatLE(2640 - row * 480, 12);
  for (const at of [24, 28, 32]) r.writeFloatLE(1, at);
  rows.push([row + 1, col + 1, o.id, o.kind, '"' + o.name + '"'].join(','));
  return r;
});
const head = Buffer.from(doo.subarray(0, 16));
head.writeUInt32LE(doo.readUInt32LE(12) + records.length, 12);
fs.writeFileSync('map/sampler.doo', Buffer.concat(
  [head, doo.subarray(16, doo.length - 8), ...records, doo.subarray(doo.length - 8)]));
fs.writeFileSync('sampler-legend.csv', rows.join('\r\n'));
console.log('matching', all.filter(o => want.test(o.name)).length, 'placed', records.length);
console.log(rows.slice(1, 13).join('\n'));
