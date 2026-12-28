// Adds units and trees to 3.0 (version 13) .doo files by cloning a sample record.
const fs = require('fs');
const units = fs.readFileSync('map/sample/war3mapUnits.doo');
const doods = fs.readFileSync('map/sample/war3map.doo');
if (units.readUInt32LE(4) !== 13 || doods.readUInt32LE(4) !== 13)
  throw new Error('unexpected version');
const footman = units.subarray(units.indexOf('hfoo'), units.indexOf('hfoo') + 115);
const tree = doods.subarray(16, 16 + 74);
function clone(template, x, y, angle) {
  const r = Buffer.from(template);
  r.writeFloatLE(x, 8); r.writeFloatLE(y, 12); r.writeFloatLE(angle, 20);
  return r;
}
const newTrees = [], newUnits = [];
for (const sx of [-1, 1])
  for (const sy of [-1, 1])
    for (let i = 0; i < 6; i++)
      for (let j = 0; j < 6; j++) {
        const t = clone(tree, sx * (2112 + i * 128), sy * (2112 + j * 128), 4.712);
        t.writeUInt32LE((i * 3 + j * 7) % 10, 4);          // vary the shape
        newTrees.push(t);
      }
[[0, -2000], [0, 2000], [-2000, 0], [2000, 0]].forEach(([x, y], i) => {
  const u = clone(footman, x, y, 4.712);
  u.writeUInt32LE(2 + i, 99);                              // unique creation number
  newUnits.push(u);
});
const grow = (head, body, added, tail) => {
  const h = Buffer.from(head); h.writeUInt32LE(h.readUInt32LE(12) + added.length, 12);
  return Buffer.concat([h, body, ...added, tail]);
};
fs.writeFileSync('map/placed.units', grow(units.subarray(0, 16),
  units.subarray(16), newUnits, Buffer.alloc(0)));
fs.writeFileSync('map/placed.doo', grow(doods.subarray(0, 16),
  doods.subarray(16, doods.length - 8), newTrees, doods.subarray(doods.length - 8)));
console.log('added', newUnits.length, 'units,', newTrees.length, 'trees');
