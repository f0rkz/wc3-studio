// Scene: a lively city under attack. node city2.js <blankMapFilesDir>
const fs = require('fs');
const { TerrainTranslator: T } = require('wc3maptranslator');
const dir = process.argv[2];
let seed = 11;
const rnd = () => (seed = (seed * 48271) % 2147483647) / 2147483647;
const pick = a => a[Math.floor(rnd() * a.length)];
const jitter = n => (rnd() - 0.5) * 2 * n;
const smooth = t => { t = Math.max(0, Math.min(1, t)); return t * t * (3 - 2 * t); };

// ---- topography (height in game units; the city itself stays level)
const PONDS = [[-2550, 2500, 560], [2550, -2450, 620]];
function height(x, y) {
  const out = Math.max(Math.abs(x), Math.abs(y)), side = Math.min(Math.abs(x), Math.abs(y));
  // rolling hills outside the walls, fading out along the four attack roads
  const rolling = 150 + 110 * Math.sin(x / 520 + 1.3) * Math.cos(y / 610)
    + 70 * Math.sin((x + y) / 330) + 40 * Math.cos((x - 2 * y) / 270);
  let h = rolling * smooth((out - 2050) / 600) * smooth((side - 384) / 500);
  // the cathedral stands on a low hill
  const hill = Math.hypot(Math.max(Math.abs(x - 1184) - 380, 0), Math.max(Math.abs(y - 1088) - 660, 0));
  h += 128 * (1 - smooth(hill / 320));
  for (const [px, py, r] of PONDS) {
    const k = 1 - smooth((Math.hypot(x - px, y - py) - r * 0.55) / (r * 0.55));
    h = h * (1 - k) - 230 * k;
  }
  return h;
}

// ---- objects
const template = fs.readFileSync('map/sample/war3map.doo').subarray(16, 90);
const known = new Map(JSON.parse(fs.readFileSync('catalog.json')).map(o => [o.id, o]));
const records = [], scorched = [];
function put(id, x, y, scale = 1, lift = 0, variation = 0) {
  const o = known.get(id);
  if (!o || o.status === 'missing') throw new Error('unusable object ' + id);
  const r = Buffer.from(template);
  r.write(id, 0, 'latin1'); r.write(id, 36, 'latin1'); r.writeUInt32LE(variation, 4);
  r.writeFloatLE(x, 8); r.writeFloatLE(y, 12); r.writeFloatLE(height(x, y) + lift, 16);
  for (const at of [24, 28, 32]) r.writeFloatLE(scale, at);
  records.push(r);
}
function fire(x, y) {       // one clear flame and two embers
  put('YOtf', x, y, 1.4, 90);
  for (let i = 0; i < 2; i++) put('YOfs', x + jitter(130), y + jitter(100), 1.2);
  scorched.push([x, y, 170]);
}
const tree = (x, y) => put('LTlt', x, y, 0.9 + rnd() * 0.3, 0, Math.floor(rnd() * 10));


// ---- wall outline, in 320-unit steps per quarter, from one gate to the next
const STEP = { E: [1, 0], e: [1, -1], S: [0, -1], n: [1, 1] };
const QUARTERS = [[1, 1, 'nEeeSeSS'], [-1, 1, 'EEeeeSS'], [-1, -1, 'EeSEeSe'], [1, -1, 'eEeEeSS']];
const outline = {};
for (const [sx, sy, moves] of QUARTERS) {
  let u = 1, v = 6;
  const pts = [[0, 0], [0, 1920], [320, 1920]];
  [...moves].forEach((m, k) => {
    const [du, dv] = STEP[m];
    const x = (u + du / 2) * 320 * sx, y = (v + dv / 2) * 320 * sy;
    const id = !dv ? 'LTw0' : !du ? 'LTw2' : du * sx * dv * sy > 0 ? 'LTw3' : 'LTw1';
    if (sx < 0 && sy < 0 && (k === 2 || k === 3)) {          // the breach
      for (let i = 0; i < 4; i++) put(pick(['ZRbd', 'ASbr']), x + jitter(150), y + jitter(110), 1.2);
      if (k === 2) fire(x, y);
    } else put(id, x, y);
    u += du; v += dv;
    pts.push([u * 320, v * 320]);
    if (k === 1 || k === moves.length - 3) put('YOmb', u * 320 * sx, v * 320 * sy, 1.1);
  });
  pts.push([1920, 0]);
  outline[sx + ',' + sy] = pts;
}
for (const g of [-1, 1]) { put('LTg1', 0, g * 1920); put('LTg3', g * 1920, 0); }

// true when (x, y) is inside the walls with "margin" to spare
function inside(x, y, margin) {
  const pts = outline[(x < 0 ? -1 : 1) + ',' + (y < 0 ? -1 : 1)];
  const px = Math.abs(x), py = Math.abs(y);
  let hit = false;
  for (let i = 0, j = pts.length - 1; i < pts.length; j = i++) {
    const [ax, ay] = pts[i], [bx, by] = pts[j];
    if ((ay > py) !== (by > py) && px < (bx - ax) * (py - ay) / (by - ay) + ax) hit = !hit;
    if (i >= 3 && j >= 2) {                                  // real wall edges only
      const t = Math.max(0, Math.min(1, ((px - ax) * (bx - ax) + (py - ay) * (by - ay))
        / ((bx - ax) ** 2 + (by - ay) ** 2 || 1)));
      if (Math.hypot(px - ax - t * (bx - ax), py - ay - t * (by - ay)) < margin) return false;
    }
  }
  return hit;
}

// ---- housing: each shape is [half width, half depth, intact ids, ruined ids]
const SMALL = [
  [160, 96, ['YS03', 'YS04', 'YS05'], ['YSr3', 'YSr4', 'YSr5']],
  [96, 160, ['YS09', 'YS10', 'YS11'], ['YSr9', 'YSra', 'YSrb']],
  [160, 160, ['YS00', 'YS01', 'YS02'], ['YSr0', 'YSr1', 'YSr2']],
  [160, 160, ['YS06', 'YS07', 'YS08'], ['YSr6', 'YSr7', 'YSr8']]];
const LARGE = [
  [224, 256, ['YS12'], ['YSrc']], [288, 288, ['YS13'], ['YSrd']],
  [256, 224, ['YS14'], ['YSre']], [288, 320, ['YS15'], ['YSrf']]];
const taken = [[1184, 1088, 380, 660]];                      // the cathedral
const free = (x, y, hw, hd) => inside(x, y, Math.max(hw, hd) + 40)
  && Math.abs(x) > 224 + hw && Math.abs(y) > 224 + hd && Math.hypot(x, y) > 420 + hw
  && !taken.some(([a, b, c, d]) => Math.abs(x - a) < hw + c + 8 && Math.abs(y - b) < hd + d + 8);
const houses = [];
function house(x, y, shape) {
  x = Math.round(x / 64) * 64; y = Math.round(y / 64) * 64;
  const [hw, hd, intact, ruined] = shape;
  if (!free(x, y, hw, hd)) return;
  taken.push([x, y, hw, hd]); houses.push([x, y, hw, hd]);
  const front = x < 0 && y < 0, broken = rnd() < (front ? 0.6 : 0.08);
  put(pick(broken ? ruined : intact), x, y, 0.92 + rnd() * 0.16);
  if (broken && rnd() < (front ? 0.45 : 0.25)) fire(x + jitter(60), y + jitter(40));
}
// first, uneven frontages along the roads; then fill in behind them
for (const [ax, ay] of [[1, 0], [-1, 0], [0, 1], [0, -1]])
  for (const side of [-1, 1])
    for (let d = 500 + jitter(80); d < 1650; d += 320 + rnd() * 160) {
      const shape = pick(ax ? [SMALL[0], SMALL[0], SMALL[2], SMALL[3]] : [SMALL[1], SMALL[1], SMALL[2], SMALL[3]]);
      const off = 200 + (ax ? shape[1] : shape[0]) + rnd() * 130;
      house(ax ? ax * d : side * off, ay ? ay * d : side * off, shape);
    }
for (let i = 0; i < 5000; i++)
  house(jitter(2100), jitter(2100), pick(rnd() < 0.12 ? LARGE : SMALL));
put('YScr', 1184, 1088);
put('YOfr', 0, 0);
// garden trees in the gaps, often a few together
for (let i = 0; i < 260; i++) {
  const x = jitter(2000), y = jitter(2000);
  if (x < 0 && y < 0 && rnd() < 0.7) continue;
  for (let n = 0; n < 1 + rnd() * 3; n++) {
    const tx = x + jitter(110), ty = y + jitter(110);
    if (free(tx, ty, 48, 48)) { taken.push([tx, ty, 20, 20]); tree(tx, ty); }
  }
}
put('BRcr', -1100, -2350); put('DRfc', -2300, -950, 1.2);
scorched.push([-1100, -2350, 330], [-2300, -950, 250]);
// woods in clumps over the hills, leaving roads and ponds clear
for (let x = -3200; x <= 3200; x += 160) for (let y = -3200; y <= 3200; y += 160) {
  const out = Math.max(Math.abs(x), Math.abs(y)), side = Math.min(Math.abs(x), Math.abs(y));
  if (out < 2400 || side < 576) continue;
  if (PONDS.some(([px, py, r]) => Math.hypot(x - px, y - py) < r + 90)) continue;
  if (Math.sin(x / 290) + Math.cos(y / 340) + Math.sin((x - y) / 450) > 0.5)
    tree(x + jitter(40), y + jitter(40));
}

// ---- ground
const { json } = T.warToJson(fs.readFileSync(dir + '/war3map.w3e'));
const w = json.map.width + 1;
const [road, plaza, pave, lawn, earth, char] =
  ['Ysqd', 'Ywmb', 'Ybtl', 'Ygsb', 'Ydrt', 'Ydtr'].map(t => json.tilePalette.indexOf(t));
json.groundHeight.forEach((_, n) => {
  const x = json.map.offset.x + (n % w) * 128;
  const y = -(json.map.offset.y + Math.floor(n / w) * 128);   // row 0 is north
  const out = Math.max(Math.abs(x), Math.abs(y)), side = Math.min(Math.abs(x), Math.abs(y));
  json.groundHeight[n] = Math.round(8192 + 4 * height(x, y));
  let t = lawn;
  if (houses.some(([a, b, c, d]) => Math.abs(x - a) < c + 48 && Math.abs(y - b) < d + 48)) t = pave;
  if (scorched.some(([a, b, r]) => Math.hypot(x - a, y - b) <= r)) t = char;
  if (side <= 192) t = road;                                       // roads always win
  if (out <= 384) t = plaza;
  if (PONDS.some(([px, py, r]) => Math.hypot(x - px, y - py) < r)) {
    t = earth; json.flags[n] |= 0x100;                             // water
  }
  json.groundTexture[n] = t;
});
fs.writeFileSync('map/city3.w3e', Buffer.from(T.jsonToWar(json).buffer));
const doo = fs.readFileSync(dir + '/war3map.doo');
const head = Buffer.from(doo.subarray(0, 16));
head.writeUInt32LE(doo.readUInt32LE(12) + records.length, 12);
fs.writeFileSync('map/city3.doo', Buffer.concat(
  [head, doo.subarray(16, doo.length - 8), ...records, doo.subarray(doo.length - 8)]));
const back = T.warToJson(fs.readFileSync('map/city3.w3e')).json;
console.log('houses', houses.length, 'objects', records.length, 'water points', back.flags.filter(f => f & 0x100).length,
  'height range', (Math.min(...back.groundHeight) - 8192) / 4, (Math.max(...back.groundHeight) - 8192) / 4);
