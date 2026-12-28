const fs = require('fs');
function slk(file) {
  const rows = {}; let y = 0;
  for (const line of fs.readFileSync(file, 'latin1').split(/\r?\n/)) {
    if (!line.startsWith('C;')) continue;
    const f = {}; for (const p of line.slice(2).split(';')) f[p[0]] = p.slice(1);
    if (f.Y) y = +f.Y;
    (rows[y] = rows[y] || {})[f.X] = (f.K || '').replace(/^"|"$/g, '');
  }
  const head = rows[1];
  return new Map(Object.values(rows).slice(1).map(r => [r[1], Object.fromEntries(Object.entries(head).map(([k, n]) => [n, r[k]]))]));
}
const d = slk('data/war3.w3mod__units__unitdata.slk'), b = slk('data/war3.w3mod__units__unitbalance.slk');
for (const id of [...Array(16)].map((_, i) => 'ncb' + i.toString(16)).concat(['ntav', 'ngwr', 'nvil', 'nvlw', 'nvlk']))
  console.log(id, (d.get(id) || {}).pathTex, 'hp', (b.get(id) || {}).HP, 'spd', (b.get(id) || {}).spd, 'move', (d.get(id) || {}).movetp);
