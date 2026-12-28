// A Stormwind-inspired city under attack, 160x160. x is east, y is north.
const fs = require('fs');
const { TerrainTranslator: T } = require('wc3maptranslator');
let seed = 23;
const rnd = () => (seed = (seed * 48271) % 2147483647) / 2147483647;
const pick = a => a[Math.floor(rnd() * a.length)];
const jitter = n => (rnd() - 0.5) * 2 * n;
const smooth = t => { t = Math.max(0, Math.min(1, t)); return t * t * (3 - 2 * t); };
function segDist(x, y, [ax, ay], [bx, by]) {
  const t = Math.max(0, Math.min(1, ((x - ax) * (bx - ax) + (y - ay) * (by - ay))
    / ((bx - ax) ** 2 + (by - ay) ** 2 || 1)));
  return Math.hypot(x - ax - t * (bx - ax), y - ay - t * (by - ay));
}
const lineDist = (x, y, line) => Math.min(...line.slice(1).map((p, i) => segDist(x, y, line[i], p)));

// ---- plan
const WALL = [[320,-5440],[1920,-5440],[3200,-5120],[5120,-5120],[5760,-4480],[5760,-1920],
  [6080,-960],[6080,1920],[5760,2240],[5760,4800],[5120,5440],[320,5440],[-320,5440],
  [-5120,5440],[-5760,4800],[-5760,1600],[-6080,1280],[-6080,-1600],[-6080,-2240],
  [-6080,-4480],[-5120,-5440],[-3200,-5440],[-1920,-5120],[-1600,-5440],[-320,-5440]];
const CANALS = [[[-2176,-4736],[-2176,-128]], [[2176,-4736],[2176,-128]]];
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
const PONDS = [];
const inWall = (x, y) => {
  let hit = false;
  for (let i = 0, j = WALL.length - 1; i < WALL.length; j = i++) {
    const [ax, ay] = WALL[i], [bx, by] = WALL[j];
    if ((ay > y) !== (by > y) && x < (bx - ax) * (y - ay) / (by - ay) + ax) hit = !hit;
  }
  return hit;
};
const wallDist = (x, y) => lineDist(x, y, [...WALL, WALL[0]]);
const canalDist = (x, y) => Math.min(...CANALS.map(c => lineDist(x, y, c)));
const streetDist = (x, y) => Math.min(...STREETS.map(s => lineDist(x, y, s)));
// land bridges: where a street crosses a canal the ground stays
const channel = (x, y) => (Math.abs(Math.abs(x) - 2176) <= 256 && y >= -4736 && y <= -128)
  || (Math.abs(y + 6208) <= 256 && Math.abs(x) <= 3456);
const harbour = (x, y) => x < -6600 + 160 * Math.sin(y / 700);
const isWater = (x, y) => harbour(x, y) || channel(x, y);
// [x, y, runs east-west]
const BRIDGES = [[-2176,-608,1], [2176,-608,1], [-2176,-3808,1], [2176,-3808,1], [0,-6208,0]];
const onBridge = (x, y, pad) => BRIDGES.some(([a, b, ew]) =>
  Math.abs(x - a) <= (ew ? 512 : 224) + pad && Math.abs(y - b) <= (ew ? 224 : 512) + pad);
function height(x, y) {
  let h = 0;
  const noise = Math.sin(x / 830) * Math.cos(y / 960) + 0.6 * Math.sin((x + y) / 470)
    + 0.4 * Math.cos((x - 2 * y) / 390);
  if (!inWall(x, y)) {
    const away = smooth((wallDist(x, y) - 350) / 900);
    h += (110 + 90 * noise) * away * smooth((Math.abs(x) - 450) / 600);
    h += (850 + 260 * noise) * smooth((y - 5900) / 1800)
      * smooth((x + 6200) / 900);                                          // mountains
  }
  if (harbour(x, y)) h = -240;
  return h;
}

const floorZ = (x, y) => {
  const a = Math.round(x / 128) * 128, b = Math.round(y / 128) * 128;
  return channel(a, b) ? 0 : ((onWall(a, b) ? Math.max(4, tierLayer(a, b)) : tierLayer(a, b)) - 2) * 128;
};
// ---- object records
const known = new Map(JSON.parse(fs.readFileSync('catalog.json')).map(o => [o.id, o]));
const tmplD = fs.readFileSync('map/sample/war3map.doo').subarray(16, 90);
const sampleU = fs.readFileSync('map/sample/war3mapUnits.doo');
const tmplU = sampleU.subarray(sampleU.indexOf('hfoo'), sampleU.indexOf('hfoo') + 115);
const doodads = [], units = [], scorched = [];
function record(tmpl, id, x, y, scale, lift) {
  const r = Buffer.from(tmpl);
  r.write(id, 0, 'latin1'); r.write(id, 36, 'latin1');
  r.writeFloatLE(x, 8); r.writeFloatLE(y, 12); r.writeFloatLE(height(x, y) + floorZ(x, y) + lift, 16);
  for (const at of [24, 28, 32]) r.writeFloatLE(scale, at);
  return r;
}
function put(id, x, y, scale = 1, lift = 0, variation = 0) {
  const o = known.get(id);
  if (!o || o.status === 'missing') throw new Error('unusable object ' + id);
  const r = record(tmplD, id, x, y, scale, lift);
  r.writeUInt32LE(variation, 4); doodads.push(r);
}
function building(id, x, y) {          // decorative, neutral (player 27)
  if (!known.has(id)) throw new Error('unknown unit ' + id);
  const r = record(tmplU, id, x, y, 1, 0);
  r.writeUInt32LE(27, 45); r.writeUInt32LE(10 + units.length, 99); units.push(r);
}
const tree = (x, y) => put('LTlt', x, y, 0.85 + rnd() * 0.4, 0, Math.floor(rnd() * 10));
function fire(x, y) {
  put('YOtf', x, y, 1.6, 110);
  for (let i = 0; i < 2; i++) put('YOfs', x + jitter(150), y + jitter(120), 1.3);
  scorched.push([x, y, 220]);
}

// ---- wall: raised ground, two cliff levels high, with openings for the gates.
// Centres are offset by 64 so each opening is exactly 640 wide on the tile grid.
const GATES = [['LTg1', 64, -5440],
  ['LTg3', -6080, -1856], ['LTg3', 6080, -576]];
const BREACH = [6080, 900];
const onWall = (x, y) => wallDist(x, y) <= 160
  && !GATES.some(([id, gx, gy]) => id === 'LTg1'
    ? Math.abs(x - gx) <= 320 && Math.abs(y - gy) < 500
    : Math.abs(y - gy) <= 320 && Math.abs(x - gx) < 500)
  ;
for (const [id, gx, gy] of GATES) {
  put(id, gx, gy);
  for (const side of [-448, 448])            // a tower on each side of the gate
    put('YOmb', gx + (id === 'LTg1' ? side : 0), gy + (id === 'LTg3' ? side : 0), 1.3);
}
for (const [x, y] of WALL)
  if (onWall(x, y)) put('YOmb', x, y, 1.25);
// ---- inner gates, and the landmarks
for (const g of INNER) put('LTg1', g.gx, g.gy + 192);
put('YScr', -2560, 4416, 1.6); put('YOfr', 0, -900, 1.6);
for (const [x, y] of [[-3392,704], [3392,704], [-1600,3136], [1600,3136]]) put('YOmb', x, y, 1.7);
put('YOmb', -4400, -2400, 2.8);                             // the mage tower
for (const x of [-420, 420]) {                              // Valley of Heroes
  for (let y = -7550; y <= -6950; y += 300) put(y % 800 ? 'YOst' : 'YOws', x, y, 1.5);
  put('YOmb', x * 1.6, -5600, 1.6); put('YOmb', x * 1.6, -7350, 1.4);
}
put('YOss', 0, -4700, 1.6);
// ---- harbour
for (const [x, y, id] of [[-7300,-2600,'NWsp'],[-7600,-900,'NWsp'],[-7200,600,'NWsd'],
  [-6950,-1800,'NWrw'],[-6900,-3400,'NWrw'],[-6950,-200,'NWrd']]) put(id, x, y);
// ---- housing: [half width, half depth, variants] with variants green, red, blue
const SHAPES = [
  [160, 96, ['YS03','YS04','YS05'], ['YSr3','YSr4','YSr5']],
  [96, 160, ['YS09','YS10','YS11'], ['YSr9','YSra','YSrb']],
  [160, 160, ['YS00','YS01','YS02'], ['YSr0','YSr1','YSr2']],
  [160, 160, ['YS06','YS07','YS08'], ['YSr6','YSr7','YSr8']]];
const BIG = [[224,256,['YS12'],['YSrc']], [256,224,['YS14'],['YSre']],
  [288,288,['YS13'],['YSrd']], [288,320,['YS15'],['YSrf']]];
const FRONTS = [[0, -5440], [5900, 900], [-6000, -1900]];
const districtOf = (x, y) => y > 1600 ? (x < 0 ? 'cathedral' : 'dwarf')
  : x < -2200 ? 'mage' : x > 2250 ? 'old' : 'trade';
const ROOFS = { trade: [1,1,2], mage: [2], old: [1,1,0], cathedral: [2,0], dwarf: [1,0] };
// ---- house rows along the streets, gardens and footpaths
const taken = [], houses = [], alleys = [], paths = [], parks = [];
const PLOTS = [[-960,-4544,256], [960,-4544,256], [960,-2800,256], [-960,-2208,256],
  [2688,2688,256], [-2688,1664,256], [-192,1536,256], [0,4608,320], [768,3712,256],
  [-512,-4960,160], [64,-4940,160], [1216,128,160], [1216,1088,160], [-1600,2496,160], [-1344,3520,160]];   // must match siege.lua
for (const [x, y, h] of PLOTS) taken.push([x, y, h, h]);
function clear(x, y, hw, hd) {           // sample the whole footprint
  for (let i = -2; i <= 2; i++) for (let j = -2; j <= 2; j++) {
    const a = x + i * hw / 2, b = y + j * hd / 2;
    if (!inWall(a, b) || wallDist(a, b) < 300 || canalDist(a, b) < 490 || onBridge(a, b, 180) || streetDist(a, b) < 205
      || PLAZAS.some(([px, py, p]) => Math.hypot(a - px, b - py) < p)
      || Math.hypot(a + 4400, b + 2400) < 420 || nearEdge(a, b)) return false;
  }
  return !taken.some(([a, b, c, d]) => Math.abs(x - a) < hw + c - 1 && Math.abs(y - b) < hd + d - 1);
}
for (const line of STREETS) for (let s = 1; s < line.length; s++) {
  const [ax, ay] = line[s - 1], [bx, by] = line[s];
  if (ax !== bx && ay !== by) continue;
  const across = ay === by, len = Math.abs(across ? bx - ax : by - ay);
  const sx = Math.sign(bx - ax), sy = Math.sign(by - ay);
  const [hw, hd, ok, ruined] = across ? SHAPES[0] : SHAPES[1];
  for (const side of [-1, 1]) {
    let run = 0, want = 2 + Math.floor(rnd() * 2), roof = null;
    for (let t = 160; t <= len - 160;) {
      const x = ax + sx * t + (across ? 0 : side * 320);
      const y = ay + sy * t + (across ? side * 320 : 0);
      if (!clear(x, y, hw, hd)) { t += 32; run = 0; roof = null; continue; }
      const choices = ROOFS[districtOf(x, y)];
      if (roof === null) roof = pick(choices);
      taken.push([x, y, hw, hd]); houses.push([x, y, hw, hd, across ? 0 : side, across ? side : 0]);
      const near = Math.min(...FRONTS.map(([a, b]) => Math.hypot(x - a, y - b)));
      const broken = rnd() < (near < 1700 ? 0.4 : 0.03);
      put((broken ? ruined : ok)[roof], x, y, 1);
      if (broken && rnd() < 0.3) fire(x + jitter(60), y + jitter(40));
      t += 320; run++;
      if (run >= want) {                 // an alley with a footpath through it
        const gx = ax + sx * (t - 160 + 192), gy = ay + sy * (t - 160 + 192);
        if (rnd() < 0.3) alleys.push({ street: across ? [gx, ay + side * 190] : [ax + side * 190, gy],
          back: across ? [gx, ay + side * 620] : [ax + side * 620, gy] });
        t += 384; run = 0; want = 2 + Math.floor(rnd() * 2); roof = null;
      }
    }
  }
}
// pocket parks in the middle of each block
const XS = [-5760, -3800, -2200, 0, 2200, 3800, 5760], YS = [-5440, -3800, -600, 1600, 3200, 5440];
for (let i = 1; i < XS.length; i++) for (let j = 1; j < YS.length; j++) {
  const cx = (XS[i - 1] + XS[i]) / 2, cy = (YS[j - 1] + YS[j]) / 2;
  let spot = null;
  for (let k = 0; k < 40 && !spot; k++) {
    const x = cx + (k ? jitter(450) : 0), y = cy + (k ? jitter(450) : 0);
    if (clear(x, y, 340, 340)) spot = [x, y];
  }
  if (!spot) continue;
  const [x, y] = spot;
  parks.push(spot); taken.push([x, y, 330, 330]);
  put('YOfn', x, y, 1);
  const ring = [];
  for (let k = 0; k <= 16; k++) ring.push([x + 300 * Math.cos(k * Math.PI / 8), y + 300 * Math.sin(k * Math.PI / 8)]);
  paths.push(ring);
  for (let k = 0; k < 4; k++) {
    const a = k * Math.PI / 2 + Math.PI / 4;
    put('YPfs', x + 210 * Math.cos(a), y + 210 * Math.sin(a), 1);
    put('ZPfw', x + 420 * Math.cos(a) + jitter(40), y + 420 * Math.sin(a) + jitter(40), 1.2);
  }
  put('YObs', x + 390, y + 90, 1); put('YObs', x - 390, y - 90, 1);
}
// winding footpaths from each alley to the nearest park
const blocked = (x, y) => nearEdge(x, y) || PLOTS.some(([a, b, h]) => Math.abs(x - a) < h && Math.abs(y - b) < h) || isWater(x, y) || !inWall(x, y) || wallDist(x, y) < 250
  || houses.some(([a, b, c, d]) => Math.abs(x - a) < c + 40 && Math.abs(y - b) < d + 40);
for (const { street, back } of alleys) {
  const near = parks.map(p => [Math.hypot(p[0] - back[0], p[1] - back[1]), p]).sort((a, b) => a[0] - b[0])[0];
  let line = [street, back];
  if (near && near[0] < 1900) {
    const [d, p] = near, bend = jitter(Math.min(350, d / 3));
    const mid = [(back[0] + p[0]) / 2 - (p[1] - back[1]) / d * bend, (back[1] + p[1]) / 2 + (p[0] - back[0]) / d * bend];
    const end = [p[0] + (back[0] - p[0]) / d * 300, p[1] + (back[1] - p[1]) / d * 300];
    const curve = [street];
    for (let t = 0; t <= 1.001; t += 0.1)
      curve.push([0, 1].map(k => (1 - t) ** 2 * back[k] + 2 * t * (1 - t) * mid[k] + t * t * end[k]));
    if (!curve.some(([x, y]) => blocked(x, y))) line = curve;
  }
  if (line.some(([x, y]) => blocked(x, y))) continue;
  paths.push(line);
  put('YOlp', street[0] + 100, street[1] + 30, 1);
}
const pathDist = (x, y) => Math.min(...paths.map(p => lineDist(x, y, p)));
// greenery: back gardens first, then loose groves, shrubs and flowers
const trunks = [];
const plantable = (x, y) => clear(x, y, 70, 70) && pathDist(x, y) > 170;
function plantTree(x, y) {
  if (!plantable(x, y) || trunks.some(([a, b]) => Math.hypot(x - a, y - b) < 190)) return;
  trunks.push([x, y]); tree(x, y);
}
for (const [x, y, hw, hd, nx, ny] of houses) {
  const bx = x + nx * (hw + 130) + jitter(70), by = y + ny * (hd + 130) + jitter(70);
  const r = rnd();
  if (r < 0.55) plantTree(bx, by);
  else if (r < 0.95 && plantable(bx, by)) put(pick(['YPbs', 'ZPsh', 'ZPfw']), bx, by, 0.9 + rnd() * 0.4);
}
for (let i = 0; i < 14000; i++) {
  const x = jitter(5600), y = jitter(5200);
  const grove = Math.sin(x / 520) + Math.cos(y / 470) + Math.sin((x + y) / 660);
  if (grove > -0.1) plantTree(x, y);
  else if (rnd() < 0.14 && plantable(x, y)) put(pick(['ZPsh', 'YPbs', 'ZPfw', 'ZPfw']), x, y, 0.8 + rnd() * 0.5);
}
// ---- damage at the four fronts
for (const [fx, fy] of FRONTS) for (let i = 0; i < 4; i++) {
  const x = fx + jitter(900), y = fy + jitter(900);
  if (!isWater(x, y)) { put(pick(['BRcr', 'DRfc']), x, y, 1.1); scorched.push([x, y, 300]); }
}
for (const [x, y, ew] of BRIDGES) {
  put(ew ? 'YT22' : 'YT20', x, y, 1);
  const r = doodads[doodads.length - 1];
  r.writeFloatLE(0, 16); r.writeFloatLE(0, 20);     // deck at bank level, facing 0
}
// ---- forest
for (let x = -6300; x <= 9300; x += 230) for (let y = -9300; y <= 9300; y += 230) {
  const tx = x + jitter(70), ty = y + jitter(70);
  if (inWall(tx, ty) || wallDist(tx, ty) < 450 || isWater(tx, ty) || (Math.abs(ty + 6208) < 480 && Math.abs(tx) <= 3700)) continue;
  if ((Math.abs(tx) < 700 && ty < 0) || (ty > -2100 && ty < -900 && tx > 0 && tx < 8200)) continue; // roads in
  if (ty > 7300 || Math.sin(tx / 610) + Math.cos(ty / 540) + Math.sin((tx - ty) / 800) > 0.25)
    tree(tx, ty);
}

// ---- ground
const dir = 'map/storm/';
const { json } = T.warToJson(fs.readFileSync(dir + 'war3map.w3e'));
const w = json.map.width + 1;
const [earth, rough, pave, cobble, lawn, white] =
  ['Ydrt','Ydtr','Ybtl','Ysqd','Ygsb','Ywmb'].map(t => json.tilePalette.indexOf(t));
json.groundHeight.forEach((_, n) => {
  const x = json.map.offset.x + (n % w) * 128;
  const y = -(json.map.offset.y + Math.floor(n / w) * 128);
  const water = isWater(x, y), h = height(x, y);
  json.groundHeight[n] = Math.round(8192 + 4 * h);
  let t = lawn;
  if (y > 6300 && h > 450) t = h > 750 ? rough : earth;
  if (inWall(x, y) && houses.some(([a,b,c,d]) => Math.abs(x-a) < c+24 && Math.abs(y-b) < d+24)) t = pave;
  if (scorched.some(([a, b, r]) => Math.hypot(x - a, y - b) <= r)) t = rough;
  if (PLAZAS.some(([a, b, p]) => Math.hypot(x - a, y - b) < p)) t = white;
  if (inWall(x, y) && pathDist(x, y) <= 88) t = white;
  if (streetDist(x, y) <= 192 || (Math.abs(x) <= 384 && y < -5400 && y > -7600)) t = cobble;
  if (water) { t = earth; json.flags[n] |= 0x100; }
  if (channel(x, y)) json.layerHeight[n] = 0;              // two cliff levels down
  if (canalDist(x, y) <= 640 || (Math.abs(y + 6208) <= 640 && Math.abs(x) <= 3900)) json.cliffTexture[n] = 16;
  if (!water && (canalDist(x, y) <= 448 || (Math.abs(y + 6208) <= 448 && Math.abs(x) <= 3550))) t = cobble;
  if (PLOTS.some(([a, b, h]) => Math.abs(x - a) <= h && Math.abs(y - b) <= h)) t = pave;
  if (!channel(x, y)) {
    const tier = tierLayer(x, y), wall = onWall(x, y);
    json.layerHeight[n] = wall ? Math.max(4, tier) : tier;
    if (wall || [UPPER, CITADEL].some(r => { const d = depth(x, y, r); return d >= 0 && d <= 256; })) t = cobble;
    if (INNER.some(g => Math.abs(x - g.gx) <= 320 && y <= g.gy && y >= g.gy - 256)) { json.flags[n] |= 0x40; t = cobble; }
  }
  if (inWall(x, y) || wallDist(x, y) <= 420) json.cliffTexture[n] = 16;   // stone city cliff
  json.groundTexture[n] = t;
});
fs.writeFileSync('map/castle.w3e', Buffer.from(T.jsonToWar(json).buffer));
function append(file, records, tail) {
  const b = fs.readFileSync(dir + file);
  const head = Buffer.from(b.subarray(0, 16));
  head.writeUInt32LE(b.readUInt32LE(12) + records.length, 12);
  return Buffer.concat([head, b.subarray(16, b.length - tail), ...records, b.subarray(b.length - tail)]);
}
fs.writeFileSync('map/castle.doo', append('war3map.doo', doodads, 8));

console.log('houses', houses.length, 'scenery', doodads.length, 'buildings', units.length,
  'water points', json.flags.filter(f => f & 0x100).length);
fs.writeFileSync('map/castle.layout.json', JSON.stringify({ houses, trunks, parks }));
