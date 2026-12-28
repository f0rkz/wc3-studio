// Records what was seen in the World Editor screenshot of ObjectSampler (overview zoom).
const fs = require('fs');
const catalog = JSON.parse(fs.readFileSync('catalog.json'));
const slot = {};
for (const line of fs.readFileSync('sampler-legend.csv', 'utf8').split(/\r?\n/).slice(1)) {
  const [r, c, id] = line.split(','); slot[`${r},${c}`] = id;
}
const span = (r, a, b) => Array.from({ length: b - a + 1 }, (_, i) => slot[`${r},${a + i}`]);
const notes = [];
const add = (ids, status, look, use) => ids.forEach(id => notes.push([id, status, look, use]));
add([...span(1,9,9), ...span(8,3,4), ...span(11,10,12), ...span(12,1,5)],
  'missing', 'green checkered placeholder in the editor', 'do not use');
add([...span(6,5,12), ...span(7,1,12)], 'untextured', 'white, untextured cliff piece', 'avoid until checked');
add(['BRcr'], 'ok', 'large reddish-brown crater with boulders', 'impact site');
add(['DRfc', 'GRfc'], 'ok', 'small glowing crater with smoke', 'impact site');
add(span(2,1,5), 'ok', 'dark charred shell of a farm building', 'burned-out building');
add(['YOfb'], 'ok', 'tall blue flame', 'magic fire');
add(['YOtf'], 'ok', 'tall orange flame with smoke', 'main fire');
add(['YOfs', 'YOf1', 'YOf2', 'YOf3'], 'ok', 'very small flame', 'cluster for scattered fires');
add(span(8,6,12).concat(span(9,1,12)), 'ok', 'intact town house, red, blue or green roof', 'living district');
add(['YScr'], 'ok', 'large stone cathedral, ruined, mossy', 'landmark');
add(span(10,6,12).concat(span(11,1,9)), 'ok', 'town house with broken, mossy roof; not charred', 'damaged district');
add(span(12,6,9), 'ok', 'small pale stone wall segment', 'low wall');
add(span(5,5,8), 'ok', 'grey stone wall with posts', 'city wall');
add(span(4,5,8), 'ok', 'dark iron gate', 'city gate');
for (const [id, status, look, use] of notes) {
  const o = catalog.find(c => c.id === id); if (o) Object.assign(o, { status, look, use });
}
fs.writeFileSync('catalog.json', JSON.stringify(catalog));
const tally = {}; catalog.filter(o => o.status).forEach(o => tally[o.status] = (tally[o.status] || 0) + 1);
console.log(tally);
