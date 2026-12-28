// Tile-level walkability of the generated city, with each gate open or shut.
const fs = require('fs');
const { TerrainTranslator: T } = require('wc3maptranslator');
const j = T.warToJson(fs.readFileSync('map/castle.w3e')).json;
const { houses, trunks, parks } = JSON.parse(fs.readFileSync('map/castle.layout.json'));
const W = j.map.width, P = W + 1;
const pt = (i, k) => (W - k) * P + i;          // k counts tiles from the south
const bridges = [[-2176,-608,1], [2176,-608,1], [-2176,-3808,1], [2176,-3808,1], [0,-6208,0]];
const gates = { south: [64,-5440,320,128], harbour: [-6080,-1856,128,320], east: [6080,-576,128,320], upper: [1856,704,384,128], citadel: [-960,3136,384,128] };
function walk(shut) {
  const solid = new Uint8Array(W * W), level = new Int8Array(W * W);
  for (let i = 0; i < W; i++) for (let k = 0; k < W; k++) {
    const c = [pt(i, k), pt(i + 1, k), pt(i, k + 1), pt(i + 1, k + 1)];
    const x = i * 128 - 10240 + 64, y = k * 128 - 10240 + 64;
    const layers = c.map(n => j.layerHeight[n]), ramp = c.every(n => j.flags[n] & 0x40);
    const bridge = bridges.some(([a, b, ew]) => Math.abs(x - a) <= (ew ? 512 : 224) && Math.abs(y - b) <= (ew ? 224 : 512));
    let s = !ramp && new Set(layers).size > 1 || c.filter(n => j.flags[n] & 0x100).length >= 3;
    if (houses.some(([a, b, hw, hd]) => Math.abs(x - a) < hw && Math.abs(y - b) < hd)) s = true;
    if (trunks.some(([a, b]) => Math.hypot(x - a, y - b) < 72) || parks.some(([a, b]) => Math.hypot(x - a, y - b) < 140)) s = true;
    if (bridge) s = false;
    if (shut.some(n => { const [a, b, hw, hd] = gates[n]; return Math.abs(x - a) <= hw && Math.abs(y - b) <= hd; })) s = true;
    solid[k * W + i] = s ? 1 : 0;
    level[k * W + i] = ramp ? -1 : layers[0];
  }
  const tile = ([x, y]) => Math.floor((y + 10240) / 128) * W + Math.floor((x + 10240) / 128);
  const seen = new Uint8Array(W * W), q = [tile([0, -3900])];
  seen[q[0]] = 1;
  for (let h = 0; h < q.length; h++) for (const d of [1, -1, W, -W]) {
    const n = q[h] + d;
    if (n < 0 || n >= W * W || seen[n] || solid[n]) continue;
    if (level[n] !== level[q[h]] && level[n] !== -1 && level[q[h]] !== -1) continue;
    seen[n] = 1; q.push(n);
  }
  return p => !!seen[tile(p)];
}
const places = { westBarracks: [-960,-4544], westSpawn: [-960,-4804], eastSpawnB: [960,-4804], innerSpawn: [-192,1276], royalSpawn: [768,3452], vendors: [-480,-1250], lowerPortal: [1216,128], workshop: [960,-2450],
  upperStreet: [0,2304], church: [-2688,2040], smith: [2688,2350], upperBarracks: [-192,1200], upperPortal: [1216,1088],
  citadel: [-960,3900], keep: [0,4200], royal: [768,3712], citadelPortal: [-1344,3520],
  southSpawn: [0,-8200], harbourSpawn: [-6350,-6100], eastSpawn: [7700,-576], southPad: [256,-6900] };
for (const [label, shut] of [['all open', []], ['inner gates shut', ['upper', 'citadel']], ['citadel shut', ['citadel']], ['outer shut', ['south', 'harbour', 'east']]]) {
  const can = walk(shut);
  console.log(label.padEnd(17), 'unreachable:', Object.keys(places).filter(k => !can(places[k])).join(' ') || 'nothing');
}
let bad = 0;
for (let n = 0; n < j.layerHeight.length; n++) for (const d of [1, P, P + 1, P - 1]) {
  const m = n + d;
  if (m < j.layerHeight.length && Math.abs(n % P - m % P) <= 1 && Math.abs(j.layerHeight[n] - j.layerHeight[m]) > 2) bad++;
}
console.log('illegal cliff steps', bad, 'ramp points', j.flags.filter(f => f & 0x40).length);
