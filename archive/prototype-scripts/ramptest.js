const fs = require('fs');
const { TerrainTranslator: T } = require('wc3maptranslator');
const RAMP = 0x40;
const { json } = T.warToJson(fs.readFileSync('map/storm/war3map.w3e'));
const w = json.map.width + 1;
const at = (x, y) => Math.round((-y - json.map.offset.y) / 128) * w + Math.round((x - json.map.offset.x) / 128);
const cobble = json.tilePalette.indexOf('Ysqd');
// rows are y offsets from the plateau's south edge: [y, layer]; 2 = ground, 3 = plateau
const VARIANTS = [
  [[0, 3], [-128, 2], [-256, 2]],     // A: ramp on the low side
  [[128, 3], [0, 3], [-128, 2]],      // B: ramp starts inside the plateau
  [[0, 3], [-128, 3], [-256, 2]],     // C: middle row raised
  [[128, 3], [0, 2], [-128, 2]],      // D: cut into the plateau
  null,                               // E: left for the editor's ramp tool
];
VARIANTS.forEach((rows, i) => {
  const cx = -4096 + i * 2048;
  for (let x = cx - 768; x <= cx + 768; x += 128)
    for (let y = 0; y <= 768; y += 128) json.layerHeight[at(x, y)] = 3;
  for (let x = cx - 768; x <= cx + 768; x += 128)
    for (let y = -384; y <= 896; y += 128) json.cliffTexture[at(x, y)] = 16;
  for (let x = cx - 256; x <= cx + 256; x += 128) {
    for (const [y, layer] of rows || []) {
      json.layerHeight[at(x, y)] = layer;
      json.flags[at(x, y)] |= RAMP;
    }
    for (let y = -640; y <= -384; y += 128) json.groundTexture[at(x, y)] = cobble;
  }
});
fs.writeFileSync('map/ramp.w3e', Buffer.from(T.jsonToWar(json).buffer));
// empty scenery, start locations only
fs.copyFileSync('map/storm/war3map.doo', 'map/ramp.doo');
const u = fs.readFileSync('map/now/war3mapUnits.doo');
const keep = [];
for (let i = 0; i < u.readUInt32LE(12); i++) {
  const r = u.subarray(16 + i * 131, 147 + i * 131);
  if (r.toString('latin1', 0, 4) === 'sloc') keep.push(r);
}
const head = Buffer.from(u.subarray(0, 16)); head.writeUInt32LE(keep.length, 12);
fs.writeFileSync('map/ramp.units', Buffer.concat([head, ...keep]));
console.log('start points', keep.length);
