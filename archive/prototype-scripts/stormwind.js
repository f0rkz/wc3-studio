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
const CANALS = [
  [[-5500,1650],[-3000,1500],[-900,1700],[1200,1550],[3300,1750],[5500,1550]],
  [[-2250,-5100],[-2100,-3000],[-2350,-1200],[-2150,1550]],
  [[2250,-4850],[2150,-2800],[2400,-1000],[2200,1600]],
  [[0,1650],[180,3000],[-120,4200],[0,5200]]];
const STREETS = [
  [[0,-5440],[0,1700],[0,2300]], [[-5600,-600],[5700,-600]], [[-5700,-3800],[5500,-3800]],
  [[-5200,3200],[5200,3200]], [[-3800,-5000],[-3800,4900]], [[3800,-4800],[3800,4600]],
  [[0,5440],[0,4900],[-600,3200]]];
const PLAZAS = [[0,-900,700], [-3000,4000,1100], [3300,4200,950]];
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
const isWater = (x, y) => {
  if (x < -6600 + 160 * Math.sin(y / 700)) return true;                    // harbour
  if (y < -5850 && y > -7200 && Math.abs(x) < 3400 && Math.abs(x) > 420) return true; // moat
  return inWall(x, y) && canalDist(x, y) < 270 && streetDist(x, y) > 270;
};
function height(x, y) {
  let h = 0;
  const noise = Math.sin(x / 830) * Math.cos(y / 960) + 0.6 * Math.sin((x + y) / 470)
    + 0.4 * Math.cos((x - 2 * y) / 390);
  if (!inWall(x, y)) {
    const away = smooth((wallDist(x, y) - 350) / 900);
    h += (110 + 90 * noise) * away * smooth((Math.abs(x) - 450) / 600);
    h += (850 + 260 * noise) * smooth((y - 5900) / 1800) * smooth((Math.abs(x) - 500) / 900)
      * smooth((x + 6200) / 900);                                          // mountains
  }
  h += 320 * (1 - smooth((Math.hypot(x - 3300, y - 4200) - 850) / 700));   // keep hill
  if (isWater(x, y)) h = -240;
  return h;
}

// ---- object records
const known = new Map(JSON.parse(fs.readFileSync('catalog.json')).map(o => [o.id, o]));
const tmplD = fs.readFileSync('map/sample/war3map.doo').subarray(16, 90);
const sampleU = fs.readFileSync('map/sample/war3mapUnits.doo');
const tmplU = sampleU.subarray(sampleU.indexOf('hfoo'), sampleU.indexOf('hfoo') + 115);
const doodads = [], units = [], scorched = [];
function record(tmpl, id, x, y, scale, lift) {
  const r = Buffer.from(tmpl);
  r.write(id, 0, 'latin1'); r.write(id, 36, 'latin1');
  r.writeFloatLE(x, 8); r.writeFloatLE(y, 12); r.writeFloatLE(height(x, y) + lift, 16);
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
// ---- walls: walk between corners using straight and 45-degree pieces
WALL.forEach((from, i) => {
  const to = WALL[(i + 1) % WALL.length];
  let [x, y] = from, guard = 0;
  const open = (from[1] === 5440 && to[1] === 5440 && from[0] === 320 && to[0] === -320)
    || (from[0] === -320 && to[0] === 320)                 // north and south gates
    || (from[0] === -6080 && from[1] === -1600);           // harbour gate
  if (open) { put('LTg1', 0, from[1]); if (from[0] === -6080) doodads.pop(), put('LTg3', -6080, -1920); }
  else while (Math.hypot(to[0] - x, to[1] - y) > 200 && guard++ < 60) {
    const dx = to[0] - x, dy = to[1] - y;
    const sx = Math.abs(dx) < 160 ? 0 : Math.sign(dx), sy = Math.abs(dy) < 160 ? 0 : Math.sign(dy);
    const diag = sx && sy && (rnd() < 0.55 || Math.abs(Math.abs(dx) - Math.abs(dy)) < 320);
    const mx = diag || Math.abs(dx) >= Math.abs(dy) ? sx : 0;
    const my = diag || Math.abs(dx) < Math.abs(dy) ? sy : 0;
    const cx = x + mx * 160, cy = y + my * 160;
    x += mx * 320; y += my * 320;
    if (cx > 5500 && cy > -2000 && cy < -1000) {           // eastern breach
      for (let k = 0; k < 5; k++) put(pick(['ZRbd', 'ASbr']), cx + jitter(220), cy + jitter(160), 1.3);
      if (rnd() < 0.6) fire(cx, cy);
    } else put(!my ? 'LTw0' : !mx ? 'LTw2' : mx * my > 0 ? 'LTw3' : 'LTw1', cx, cy);
  }
  if (!open) put('YOmb', from[0], from[1], 1.25);
});
// ---- landmarks
put('YScr', -3000, 4200, 1.9); put('YOfr', 0, -900, 1.6); put('YOfr', -3000, 3100, 1.2);
building('hcas', 3300, 4350);
for (const [dx, dy] of [[-650,-450],[650,-450],[-650,500],[650,500]]) building('hgtw', 3300 + dx, 4350 + dy);
for (const [id, x, y] of [['hbla',1100,4300],['harm',1700,3850],['hbla',1500,4850],['hrtt',900,3750]])
  building(id, x, y);
put('YOmb', -4400, -2400, 2.8);                             // the mage tower
for (const x of [-420, 420]) {                              // Valley of Heroes
  for (let y = -7100; y <= -5900; y += 400) put(y % 800 ? 'YOst' : 'YOws', x, y, 1.5);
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
const FRONTS = [[0, -5440], [5900, -1500], [-6000, -1900], [0, 5440]];
const districtOf = (x, y) => y > 1600 ? (x < 0 ? 'cathedral' : 'dwarf')
  : x < -2200 ? 'mage' : x > 2250 ? 'old' : 'trade';
const ROOFS = { trade: [1,1,2], mage: [2], old: [1,1,0], cathedral: [2,0], dwarf: [1,0] };
const taken = [];
const free = (x, y, hw, hd) => {
  const r = Math.max(hw, hd);
  return inWall(x, y) && wallDist(x, y) > r + 130 && canalDist(x, y) > r + 260
    && streetDist(x, y) > Math.min(hw, hd) + 170
    && !PLAZAS.some(([a, b, p]) => Math.hypot(x - a, y - b) < p + r)
    && Math.hypot(x + 4400, y + 2400) > 500 + r
    && !(x > 500 && x < 2100 && y > 3400 && y < 5200)
    && !taken.some(([a, b, c, d]) => Math.abs(x - a) < hw + c + 16 && Math.abs(y - b) < hd + d + 16);
};
const houses = [];
for (let i = 0; i < 40000; i++) {
  const x = Math.round(jitter(5900) / 64) * 64, y = Math.round(jitter(5300) / 64) * 64;
  const d = districtOf(x, y), sd = streetDist(x, y);
  if (sd > 850 && rnd() < 0.85) continue;                  // cluster along streets
  if (d === 'mage' && rnd() < 0.6) continue;               // roomy, with gardens
  const [hw, hd, ok, ruined] = pick(rnd() < (d === 'old' ? 0.04 : 0.12) ? BIG : SHAPES);
  if (!free(x, y, hw, hd)) continue;
  taken.push([x, y, hw, hd]); houses.push([x, y, hw, hd]);
  const near = Math.min(...FRONTS.map(([a, b]) => Math.hypot(x - a, y - b)));
  const broken = rnd() < (near < 1900 ? 0.5 : 0.04);
  const list = broken ? ruined : ok;
  const id = list.length === 1 ? list[0] : list[pick(ROOFS[d])];
  put(id, x, y, 0.92 + rnd() * 0.16);
  if (broken && rnd() < 0.3) fire(x + jitter(70), y + jitter(50));
}
// ---- damage at the four fronts
for (const [fx, fy] of FRONTS) for (let i = 0; i < 4; i++) {
  const x = fx + jitter(900), y = fy + jitter(900);
  if (!isWater(x, y)) { put(pick(['BRcr', 'DRfc']), x, y, 1.1); scorched.push([x, y, 300]); }
}
// ---- gardens, parks and forest
for (let i = 0; i < 9000; i++) {
  const x = jitter(5800), y = jitter(5200);
  const d = districtOf(x, y);
  if (d === 'mage' || rnd() < 0.18)
    if (free(x, y, 60, 60)) { taken.push([x, y, 30, 30]); tree(x, y); }
}
for (let x = -6300; x <= 9300; x += 230) for (let y = -9300; y <= 9300; y += 230) {
  const tx = x + jitter(70), ty = y + jitter(70);
  if (inWall(tx, ty) || wallDist(tx, ty) < 450 || isWater(tx, ty)) continue;
  if (Math.abs(tx) < 700 || (ty > -2100 && ty < -900 && tx > 0 && tx < 8200)) continue; // roads in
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
  if (inWall(x, y) && houses.some(([a,b,c,d]) => Math.abs(x-a) < c+64 && Math.abs(y-b) < d+64)) t = pave;
  if (scorched.some(([a, b, r]) => Math.hypot(x - a, y - b) <= r)) t = rough;
  if (PLAZAS.some(([a, b, p]) => Math.hypot(x - a, y - b) < p)) t = white;
  if (streetDist(x, y) <= 192 || (Math.abs(x) <= 384 && y < -5400 && y > -7600)) t = cobble;
  if (water) { t = earth; json.flags[n] |= 0x100; }
  json.groundTexture[n] = t;
});
fs.writeFileSync('map/storm.w3e', Buffer.from(T.jsonToWar(json).buffer));
function append(file, records, tail) {
  const b = fs.readFileSync(dir + file);
  const head = Buffer.from(b.subarray(0, 16));
  head.writeUInt32LE(b.readUInt32LE(12) + records.length, 12);
  return Buffer.concat([head, b.subarray(16, b.length - tail), ...records, b.subarray(b.length - tail)]);
}
fs.writeFileSync('map/storm.doo', append('war3map.doo', doodads, 8));
fs.writeFileSync('map/storm.units', append('war3mapUnits.doo', units, 0));
console.log('houses', houses.length, 'scenery', doodads.length, 'buildings', units.length,
  'water points', json.flags.filter(f => f & 0x100).length);
