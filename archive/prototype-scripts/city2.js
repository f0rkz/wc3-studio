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

// Damage is worst to the south-west, where the attack broke through.
for (const sx of [-1, 1]) for (const sy of [-1, 1])
  for (const ax of [544, 1056, 1536]) for (const ay of [544, 1056, 1536]) {
    if (sx > 0 && sy > 0 && ax > 544) continue;            // cathedral hill
    const x = sx * ax, y = sy * ay, flat = ay >= ax;
    const front = sx < 0 && sy < 0;
    if (rnd() < (front ? 0.6 : 0.1)) {
      put(pick(flat ? ['YSr3', 'YSr4', 'YSr5'] : ['YSr9', 'YSra', 'YSrb']), x, y);
      if (rnd() < (front ? 0.6 : 0.3)) fire(x + jitter(60), y + jitter(40));
    } else put(pick(flat ? ['YS03', 'YS04', 'YS05'] : ['YS09', 'YS10', 'YS11']), x, y);
    if (!front && rnd() < 0.7) tree(x + sx * 256, y + sy * 256);
  }
put('YScr', 1184, 1088);
put('YOfr', 0, 0);
for (const s of [-1, 1]) {
  put('LTg1', 0, s * 1920); put('LTg3', s * 1920, 0);
  for (const side of [-1, 1]) for (let k = 0; k < 5; k++) {
    const along = side * (480 + 320 * k);
    for (const [x, y, id] of [[along, s * 1920, 'LTw0'], [s * 1920, along, 'LTw2']]) {
      if (x < 0 && y < 0 && (k === 1 || k === 2)) {        // the breach
        for (let i = 0; i < 4; i++) put(pick(['ZRbd', 'ASbr']), x + jitter(150), y + jitter(110), 1.2);
        if (k === 1) fire(x, y);
      } else put(id, x, y);
    }
  }
}
put('BRcr', -1100, -2350); put('DRfc', -2300, -950, 1.2);
scorched.push([-1100, -2350, 330], [-2300, -950, 250]);
// woods in clumps over the hills, leaving roads and ponds clear
for (let x = -3200; x <= 3200; x += 160) for (let y = -3200; y <= 3200; y += 160) {
  const out = Math.max(Math.abs(x), Math.abs(y)), side = Math.min(Math.abs(x), Math.abs(y));
  if (out < 2180 || side < 576) continue;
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
  if (out <= 1792 && side <= 768) t = pave;                        // paved blocks by the roads
  if (scorched.some(([a, b, r]) => Math.hypot(x - a, y - b) <= r)) t = char;
  if (side <= 192) t = road;                                       // roads always win
  if (out <= 384) t = plaza;
  if (PONDS.some(([px, py, r]) => Math.hypot(x - px, y - py) < r)) {
    t = earth; json.flags[n] |= 0x100;                             // water
  }
  json.groundTexture[n] = t;
});
fs.writeFileSync('map/city2.w3e', Buffer.from(T.jsonToWar(json).buffer));
const doo = fs.readFileSync(dir + '/war3map.doo');
const head = Buffer.from(doo.subarray(0, 16));
head.writeUInt32LE(doo.readUInt32LE(12) + records.length, 12);
fs.writeFileSync('map/city2.doo', Buffer.concat(
  [head, doo.subarray(16, doo.length - 8), ...records, doo.subarray(doo.length - 8)]));
const back = T.warToJson(fs.readFileSync('map/city2.w3e')).json;
console.log('objects', records.length, 'water points', back.flags.filter(f => f & 0x100).length,
  'height range', (Math.min(...back.groundHeight) - 8192) / 4, (Math.max(...back.groundHeight) - 8192) / 4);
