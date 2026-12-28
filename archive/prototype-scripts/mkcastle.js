// rows.js -> castle.js: the same city rebuilt in three walled levels.
const fs = require('fs');
let s = fs.readFileSync('rows.js', 'utf8').replace(/\r/g, '');
function sub(a, b, all) { if (!s.includes(a)) throw new Error('missing: ' + a); s = all ? s.split(a).join(b) : s.replace(a, () => b); }
function block(from, to, text) {
  const a = s.indexOf(from), b = s.indexOf(to);
  if (a < 0 || b < 0 || b < a) throw new Error('marker missing: ' + from);
  s = s.slice(0, a) + text + s.slice(b);
}
block('const CANALS = [', 'const PONDS = [];', `const CANALS = [[[-2176,-4736],[-2176,-128]], [[2176,-4736],[2176,-128]]];
const STREETS = [
  [[0,-5440],[0,-128]], [[-5600,-608],[5700,-608]], [[-5700,-3808],[5500,-3808]],
  [[-5200,3200],[-3968,3200]], [[3968,3200],[5200,3200]], [[-3968,-5000],[-3968,4900]], [[3968,-4800],[3968,4600]],
  [[1856,-608],[1856,2304]], [[-3200,2304],[3200,2304]], [[-960,2304],[-960,4096]], [[-960,4096],[0,4096]]];
const PLAZAS = [[64,-4920,460], [-5560,-1856,460], [5560,-576,460], [0,-900,700], [-2560,4416,850],
  [1856,192,480], [1856,1024,420], [-960,2624,420], [-960,3456,420]];
// ---- the three levels: ground 2, upper city 3, citadel 4; each edge carries a parapet one higher
const UPPER = [-3584, 3584, 512, 5440], CITADEL = [-1792, 1792, 2944, 5440];
const depth = (x, y, [x0, x1, y0, y1]) => y > y1 ? -1 : Math.min(x - x0, x1 - x, y - y0);
const INNER = [{ gx: 1856, gy: 512, rect: UPPER }, { gx: -960, gy: 2944, rect: CITADEL }];
const inOpening = (x, y, g) => Math.abs(x - g.gx) <= 320 && y < g.gy + 512;
const nearEdge = (x, y) => [UPPER, CITADEL].some(r => { const d = depth(x, y, r); return d > -350 && d < 420; });
function tierLayer(x, y) {
  let layer = 2;
  INNER.forEach((g, i) => {
    const d = depth(x, y, g.rect);
    if (d >= 0) layer = 3 + i + (d >= 128 && d <= 256 && !inOpening(x, y, g) ? 1 : 0);
  });
  return layer;
}
`);
sub(`const channel = (x, y) => (Math.abs(y - 1664) <= 256 && Math.abs(x) <= 5120)
  || (Math.abs(Math.abs(x) - 2176) <= 256 && y >= -4736 && y <= 1664)`,
  `const channel = (x, y) => (Math.abs(Math.abs(x) - 2176) <= 256 && y >= -4736 && y <= -128)`);
sub(`,
  [0,1664,0], [-3808,1664,0], [3808,1664,0], [0,-6208,0]];`, `, [0,-6208,0]];`);
sub(' * smooth((Math.abs(x) - 500) / 900)', '');
sub('  h += 320 * (1 - smooth((Math.hypot(x - 3300, y - 4200) - 850) / 700));   // keep hill\n', '');
// objects stand on their level
sub('r.writeFloatLE(height(x, y) + lift, 16);', 'r.writeFloatLE(height(x, y) + floorZ(x, y) + lift, 16);');
sub('// ---- object records', `const floorZ = (x, y) => {
  const a = Math.round(x / 128) * 128, b = Math.round(y / 128) * 128;
  return channel(a, b) ? 0 : ((onWall(a, b) ? Math.max(4, tierLayer(a, b)) : tierLayer(a, b)) - 2) * 128;
};
// ---- object records`);
sub(`const GATES = [['LTg1', 64, -5440], ['LTg1', 64, 5440],`, `const GATES = [['LTg1', 64, -5440],`);
sub("1.3, 256);", "1.3);"); sub("put('YOmb', x, y, 1.25, 256);", "put('YOmb', x, y, 1.25);");
block('// ---- landmarks', "put('YOmb', -4400, -2400, 2.8);", `// ---- inner gates, and the landmarks
for (const g of INNER) put('LTg1', g.gx, g.gy + 192);
put('YScr', -2560, 4416, 1.6); put('YOfr', 0, -900, 1.6);
for (const [x, y] of [[-3392,704], [3392,704], [-1600,3136], [1600,3136]]) put('YOmb', x, y, 1.7);
`);
sub(`[[0, -5440], [5900, 900], [-6000, -1900], [0, 5440]];`, `[[0, -5440], [5900, 900], [-6000, -1900]];`);
block('const PLOTS = [', 'for (const [x, y, h] of PLOTS)', `const PLOTS = [[-960,-4544,256], [960,-4544,256], [960,-2800,256], [-960,-2208,256],
  [2688,2688,256], [-2688,1664,256], [-192,1536,256], [0,4608,320], [768,3712,256],
  [-512,-4960,160], [64,-4940,160], [1216,128,160], [1216,1088,160], [-1600,2496,160], [-1344,3520,160]];   // must match siege.lua
`);
sub(`      || Math.hypot(a + 4400, b + 2400) < 420
      || (a > 500 && a < 2100 && b > 3400 && b < 5200)) return false;`,
  `      || Math.hypot(a + 4400, b + 2400) < 420 || nearEdge(a, b)) return false;`);
sub(`const blocked = (x, y) => PLOTS`, `const blocked = (x, y) => nearEdge(x, y) || PLOTS`);
block('// can a hero still walk everywhere?', '// ---- damage at the four fronts', '');
sub('Math.abs(tx) < 700 || (ty', '(Math.abs(tx) < 700 && ty < 0) || (ty');
// ground: levels, parapets and ramps
sub('  if (onWall(x, y)) { json.layerHeight[n] = 4; t = cobble; }\n  if (wallDist(x, y) <= 420) json.cliffTexture[n] = 16;   // stone city cliff\n',
`  if (!channel(x, y)) {
    const tier = tierLayer(x, y), wall = onWall(x, y);
    json.layerHeight[n] = wall ? Math.max(4, tier) : tier;
    if (wall || [UPPER, CITADEL].some(r => { const d = depth(x, y, r); return d >= 0 && d <= 256; })) t = cobble;
    if (INNER.some(g => Math.abs(x - g.gx) <= 320 && y <= g.gy && y >= g.gy - 256)) { json.flags[n] |= 0x40; t = cobble; }
  }
  if (inWall(x, y) || wallDist(x, y) <= 420) json.cliffTexture[n] = 16;   // stone city cliff
`);
sub('map/rows.', 'map/castle.', true);
sub("fs.writeFileSync('map/castle.units', append('war3mapUnits.doo', units, 0));", '');
s += `fs.writeFileSync('map/castle.layout.json', JSON.stringify({ houses, trunks, parks }));\n`;
fs.writeFileSync('castle.js', s);
