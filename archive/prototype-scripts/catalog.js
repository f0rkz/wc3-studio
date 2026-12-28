// Builds catalog.json from the extracted tables, and searches it:
//   node catalog.js build      node catalog.js find <word> [word...]
const fs = require('fs');
if (process.argv[2] === 'find') {
  const words = process.argv.slice(3).map(s => s.toLowerCase());
  for (const o of JSON.parse(fs.readFileSync('catalog.json')))
    if (words.every(s => `${o.name} ${o.kind} ${o.category} ${o.model} ${o.look ?? ""} ${o.use ?? ""}`.toLowerCase().includes(s)))
      console.log(o.id, o.kind, o.name, `[${o.tilesets}]`, "x" + o.variations, o.status ?? "unseen", o.look ?? "");
  process.exit();
}
const read = f => fs.readFileSync('data/' + f, 'utf8').replace(/^\uFEFF/, '');
function slk(f) {
  const cells = []; let x = 1, y = 1;
  for (const line of read(f).split(/\r?\n/)) {
    if (line[0] !== 'C' && line[0] !== 'F') continue;
    let value;
    for (const m of line.matchAll(/;([XYK])("(?:[^"]|"")*"|[^;]*)/g)) {
      if (m[1] === 'X') x = +m[2]; else if (m[1] === 'Y') y = +m[2];
      else value = m[2].replace(/^"|"$/g, '');
    }
    if (line[0] === 'C' && value !== undefined) (cells[y] ??= [])[x] = value;
  }
  const head = cells[1];
  return cells.slice(2).filter(Boolean).map(r =>
    Object.fromEntries(head.map((h, i) => [h, r[i]]).filter(e => e[0])));
}
const all = fs.readdirSync('data');
const strings = {}, unitNames = {};
for (const f of all.filter(f => /worldedit.*strings/.test(f)))
  for (const m of read(f).matchAll(/^(\w+)=(.*)$/gm)) strings[m[1]] = m[2].trim().replace(/^"|"$/g, '');
for (const f of all.filter(f => /unitstrings/.test(f))) {
  let id;
  for (const line of read(f).split(/\r?\n/)) {
    let m;
    if ((m = line.match(/^\[(\w{4})\]/))) id = m[1];
    else if ((m = line.match(/^(Name|EditorSuffix)=(.*)/)) && id)
      (unitNames[id] ??= {})[m[1]] = m[2].replace(/"/g, '').trim();
  }
}
const text = s => { for (let i = 0; i < 3 && strings[s]; i++) s = strings[s]; return s ?? ''; };
const named = (r, id) => [text(r.Name), text(r.EditorSuffix)].filter(s => s && s !== '_').join(' ') || id;
const out = [];
for (const [file, kind, idCol] of [['war3.w3mod__doodads__doodads.slk', 'doodad', 'doodID'],
    ['war3.w3mod__units__destructabledata.slk', 'destructible', 'DestructableID']])
  for (const r of slk(file))
    out.push({ id: r[idCol], kind, name: named(r, r[idCol]), category: r.category,
      tilesets: r.tilesets, variations: +r.numVar || 1, model: r.file });
const ui = Object.fromEntries(slk('war3.w3mod__units__unitui.slk').map(r => [r.unitUIID, r]));
for (const r of slk('war3.w3mod__units__unitdata.slk')) {
  const id = r.unitID, n = unitNames[id] || {}, u = ui[id] || {};
  out.push({ id, kind: 'unit', name: [n.Name || u.name || id, n.EditorSuffix].filter(Boolean).join(' '),
    category: r.race, tilesets: u.tilesets || '', variations: 1, model: u.file || '' });
}
fs.writeFileSync('catalog.json', JSON.stringify(out));
const tally = {}; for (const o of out) tally[o.kind] = (tally[o.kind] || 0) + 1;
console.log(tally, 'variations', out.reduce((a, o) => a + o.variations, 0),
  'unnamed', out.filter(o => o.name === o.id || /WESTRING/.test(o.name)).length);
