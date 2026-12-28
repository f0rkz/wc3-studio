// City layout matching defense-prototype.lua: plaza, roads, four districts and a
// forest belt with a gate-sized opening on each road. node city.js <mapFilesDir>
const fs = require('fs');
const { TerrainTranslator: T } = require('wc3maptranslator');
const dir = process.argv[2];
const { json } = T.warToJson(fs.readFileSync(dir + '/war3map.w3e'));
const w = json.map.width + 1, h = json.map.height + 1;
const tile = id => { const i = json.tilePalette.indexOf(id);
  if (i < 0) throw new Error('tile ' + id + ' not in palette'); return i; };
const [road, plaza, district, grass, dirt] =
  ['Ysqd', 'Ywmb', 'Ybtl', 'Ygsb', 'Ydrt'].map(tile);
for (let j = 0; j < h; j++)
  for (let i = 0; i < w; i++) {
    const x = Math.abs(json.map.offset.x + i * 128), y = Math.abs(json.map.offset.y + j * 128);
    const out = Math.max(x, y), side = Math.min(x, y);
    let t = out <= 2048 ? grass : dirt;
    if (out >= 640 && out <= 1280 && side <= 768) t = district;
    if (side <= 192 && out <= 3072) t = road;
    if (out <= 384) t = plaza;
    json.groundTexture[j * w + i] = t;
  }
fs.writeFileSync('map/city.w3e', Buffer.from(T.jsonToWar(json).buffer));

const doo = fs.readFileSync(dir + '/war3map.doo');
if (doo.readUInt32LE(4) !== 13) throw new Error('unexpected doodad version');
const tree = fs.readFileSync('map/sample/war3map.doo').subarray(16, 90);
const trees = [];
for (let x = -3136; x <= 3136; x += 128)
  for (let y = -3136; y <= 3136; y += 128) {
    const out = Math.max(Math.abs(x), Math.abs(y)), side = Math.min(Math.abs(x), Math.abs(y));
    if (out < 2112 || side < 768) continue;          // city and attack lanes
    if (x < -2500 && y > 2500) continue;             // script's hidden corner
    const r = Buffer.from(tree);
    r.writeFloatLE(x, 8); r.writeFloatLE(y, 12);
    r.writeUInt32LE(Math.abs(x * 7 + y * 13) / 64 % 10 | 0, 4);
    trees.push(r);
  }
const head = Buffer.from(doo.subarray(0, 16));
head.writeUInt32LE(doo.readUInt32LE(12) + trees.length, 12);
fs.writeFileSync('map/city.doo', Buffer.concat(
  [head, doo.subarray(16, doo.length - 8), ...trees, doo.subarray(doo.length - 8)]));
console.log('trees', trees.length);
