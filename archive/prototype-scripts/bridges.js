const fs = require('fs');
const rows = {}; let y = 0;
for (const line of fs.readFileSync('data/war3.w3mod__units__destructabledata.slk', 'latin1').split(/\r?\n/)) {
  if (!line.startsWith('C;')) continue;
  const f = {}; for (const p of line.slice(2).split(';')) f[p[0]] = p.slice(1);
  if (f.Y) y = +f.Y;
  (rows[y] = rows[y] || {})[f.X] = (f.K || '').replace(/^"|"$/g, '');
}
const head = rows[1], col = n => Object.keys(head).find(k => head[k] === n);
for (const r of Object.values(rows)) if (['YT14','YT18','YT20','YT22','YT12','YY14','YY22','YT67','EB10'].includes(r[col('DestructableID')] || r[1]))
  console.log(r[1], r[col('pathTex')], 'dead:', r[col('pathTexDeath')], 'file:', r[col('file')], 'flat:', r[col('flatten')] || r[col('fixedRot')]);
console.log(Object.values(head).join(','));
