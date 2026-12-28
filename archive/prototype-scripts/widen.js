// Moves the harbour coastline west on the current map (terrain, pathing, ships).
const fs = require('fs');
const { TerrainTranslator: T } = require('wc3maptranslator');
const raw = fs.readFileSync('map/now/war3map.w3e');
const j = T.warToJson(raw).json;
const same = Buffer.compare(T.jsonToWar(j).buffer, raw) === 0;
if (!same) throw new Error('w3e does not round-trip: ' + raw.readUInt32LE(4));
const P = j.map.width + 1, off = j.map.offset;
const n = (x, y) => ((-y - off.y) / 128) * P + (x - off.x) / 128;
const coast = y => -7300 + 120 * Math.sin(y / 700);
const isWet = (x, y) => (j.flags[n(x, y)] & 0x100) !== 0;
const made = [];
for (let y = -9472; y <= 9216; y += 128) for (let x = -8192; x <= -6016; x += 128) {
  if (!isWet(x, y) || x < coast(y)) continue;
  const i = n(x, y);
  j.flags[i] &= ~0x100;
  j.groundHeight[i] = 8192; j.layerHeight[i] = 2;
  made.push([x, y, i]);
}
for (const [x, y, i] of made) {          // paved quay along the wall, grass toward the sea
  const ref = n(x > -6900 ? -6400 : -5760 + 256, y);
  j.groundTexture[i] = x > -6900 ? j.groundTexture[n(-6272, -1856)] : j.groundTexture[n(-5824, -1024)];
  if (j.groundVariation) j.groundVariation[i] = j.groundVariation[ref];
}
fs.writeFileSync('map/wide.w3e', T.jsonToWar(j).buffer);
const w = Buffer.from(fs.readFileSync('map/now/war3map.wpm'));
const W = w.readUInt32LE(8), idx = (x, y) => 16 + Math.floor((y + 10240) / 32) * W + Math.floor((x + 10240) / 32);
const dry = w[idx(-6368, -5900)];
if (dry & 2) throw new Error('reference cell is blocked');
let cells = 0;
for (let y = -9456; y < 9200; y += 32) for (let x = -8176; x < -6256; x += 32) {
  const corners = [0, 128].flatMap(a => [0, 128].map(b => [Math.floor(x / 128) * 128 + a, Math.floor(y / 128) * 128 + b]));
  const wasWet = corners.some(([a, b]) => made.some(m => false) );
  const nowDry = corners.every(([a, b]) => !isWet(a, b));
  if (!nowDry || x < coast(y) + 128) continue;
  if (x < -6420 && w[idx(x, y)] !== dry) { w[idx(x, y)] = dry; cells++; }
}
fs.writeFileSync('map/wide.wpm', w);
const doo = Buffer.from(fs.readFileSync('map/now/war3map.doo'));
let ships = 0;
for (const id of ['NWsp', 'NWrw', 'NWsd', 'NWrd'])
  for (let p = doo.indexOf(id); p >= 0; p = doo.indexOf(id, p + 4)) {
    const x = doo.readFloatLE(p + 8);
    if (x < -6600 && x > -7800) { doo.writeFloatLE(x - 800, p + 8); ships++; }
  }
fs.writeFileSync('map/wide.doo', doo);
console.log('points made land', made.length, 'pathing cells opened', cells, 'ships moved', ships);
let s = fs.readFileSync('../siege.lua', 'utf8');
function sub(a, b) { if (s.split(a).length !== 2) throw new Error('not exactly once: ' + a); s = s.replace(a, () => b); }
sub('spawn = { -6420, -6280, -6800, -5400 }', 'spawn = { -7000, -6450, -6800, -5400 }');
sub('Stormwind Siege v0.9. ', 'Stormwind Siege v0.10. ');
fs.writeFileSync('../siege.lua', s);
let t = fs.readFileSync('map/now/war3map.wts', 'utf8');
if (!t.includes('Stormwind Siege v0.9') || !t.includes('v0.9 playtest')) throw new Error('name strings');
fs.writeFileSync('map/pkg.wts', t.replace('Stormwind Siege v0.9', 'Stormwind Siege v0.10').replace('v0.9 playtest', 'v0.10 playtest'));
