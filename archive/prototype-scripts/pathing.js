// The editor never recalculated pathing for generated terrain: derive cliff blocking from the w3e.
const fs = require('fs');
const { TerrainTranslator: T } = require('wc3maptranslator');
const j = T.warToJson(fs.readFileSync('map/now/war3map.w3e')).json, P = j.map.width + 1, off = j.map.offset;
const n = (x, y) => ((-y - off.y) / 128) * P + (x - off.x) / 128;
const w = Buffer.from(fs.readFileSync('map/now/war3map.wpm')), W = w.readUInt32LE(8);
const idx = (x, y) => 16 + Math.floor((y + 10240) / 32) * W + Math.floor((x + 10240) / 32);
const tally = {}; for (let i = 16; i < w.length; i++) tally[w[i]] = (tally[w[i]] || 0) + 1;
console.log('pathing values', JSON.stringify(tally));
const OPEN = w[idx(0, -3904)], BLOCK = 0x0A | (OPEN & 0x40);
const bridges = [[-2176,-608,1], [2176,-608,1], [-2176,-3808,1], [2176,-3808,1], [0,-6208,0]];
const onBridge = (x, y) => bridges.some(([a, b, ew]) => Math.abs(x - a) <= (ew ? 512 : 256) && Math.abs(y - b) <= (ew ? 256 : 512));
// 1. the canal that was filled in when the castle was built still blocks
let cleared = 0;
for (let y = 1312; y < 2016; y += 32) for (let x = -5376; x < 5376; x += 32) {
  const a = Math.floor(x / 128) * 128, b = Math.floor(y / 128) * 128;
  const c = [n(a, b), n(a + 128, b), n(a, b + 128), n(a + 128, b + 128)];
  const flat = new Set(c.map(i => j.layerHeight[i])).size === 1 && !c.some(i => j.flags[i] & 0x100);
  if (flat && w[idx(x, y)] & 2) { w[idx(x, y)] = OPEN; cleared++; }
}
// 2. every cliff face that is not a ramp or bridge blocks walking and building
let added = 0, tiles = 0;
for (let y = -9472; y < 9216; y += 128) for (let x = -9472; x < 9472; x += 128) {
  const c = [n(x, y), n(x + 128, y), n(x, y + 128), n(x + 128, y + 128)];
  if (new Set(c.map(i => j.layerHeight[i])).size === 1) continue;
  if (c.every(i => j.flags[i] & 0x40) || onBridge(x + 64, y + 64)) continue;
  tiles++;
  for (let dy = 0; dy < 128; dy += 32) for (let dx = 0; dx < 128; dx += 32) {
    const k = idx(x + dx, y + dy);
    if (!(w[k] & 2)) { w[k] |= 0x0A; added++; }
  }
}
fs.writeFileSync('map/path.wpm', w);
console.log('cliff tiles', tiles, 'cells newly blocked', added, 'stale canal cells cleared', cleared);
