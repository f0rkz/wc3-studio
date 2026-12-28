// Scene: "a burning cityscape". node burning.js <blankMapFilesDir>
const fs = require('fs');
const { TerrainTranslator: T } = require('wc3maptranslator');
const dir = process.argv[2];
let seed = 7;
const rnd = () => (seed = (seed * 48271) % 2147483647) / 2147483647;
const pick = a => a[Math.floor(rnd() * a.length)];
const jitter = n => (rnd() - 0.5) * 2 * n;
const template = fs.readFileSync('map/sample/war3map.doo').subarray(16, 90);
const known = new Map(JSON.parse(fs.readFileSync('catalog.json')).map(o => [o.id, o]));
const records = [], scorched = [];
function put(id, x, y, scale = 1, z = 0) {
  const o = known.get(id);
  if (!o || o.status === 'missing') throw new Error('unusable object ' + id);
  const r = Buffer.from(template);
  r.write(id, 0, 'latin1'); r.write(id, 36, 'latin1'); r.writeUInt32LE(0, 4);
  r.writeFloatLE(x, 8); r.writeFloatLE(y, 12); r.writeFloatLE(z, 16);
  for (const at of [24, 28, 32]) r.writeFloatLE(scale, at);
  records.push(r);
}
function fire(x, y) {
  put('YOtf', x, y, 2 + rnd(), 120 + rnd() * 80);
  for (let i = 0; i < 4; i++)
    put(pick(['YOfs', 'YOf1', 'YOf2']), x + jitter(200), y + jitter(160), 2 + rnd());
  put('LOsm', x + jitter(60), y + jitter(60), 2);
  scorched.push([x, y, 300]);
}
// streets, houses and lots in the four quarters
for (const sx of [-1, 1]) for (const sy of [-1, 1])
  for (const ax of [544, 1056, 1536]) for (const ay of [544, 1056, 1536]) {
    if (sx > 0 && sy > 0 && ax > 544) continue;            // cathedral
    const x = sx * ax, y = sy * ay, flat = ay >= ax, roll = rnd();
    if (roll < 0.6) {
      put(pick(flat ? ['YSr3', 'YSr4', 'YSr5'] : ['YSr9', 'YSra', 'YSrb']), x, y);
      if (rnd() < 0.75) fire(x + jitter(90), y + jitter(60));
    } else if (roll < 0.72) {
      put(pick(['LSsb', 'LSsi', 'LSsf']), x, y); fire(x + jitter(120), y - 100);
    } else if (roll < 0.86) {
      put('BRcr', x, y); put('DRfc', x, y, 1.3); scorched.push([x, y, 384]);
      for (let i = 0; i < 4; i++) put(pick(['ASbr', 'ZRbs']), x + jitter(240), y + jitter(240), 1.2);
    } else put(pick(flat ? ['YS03', 'YS04', 'YS05'] : ['YS09', 'YS10', 'YS11']), x, y);
  }
put('YScr', 1184, 1088);
fire(1000, 800); fire(1350, 1400);
put('YOfr', 0, 0); scorched.push([0, 0, 320]);
// walls with a gate on each road; a few segments are breached
for (const s of [-1, 1]) {
  put('LTg1', 0, s * 1920); put('LTg3', s * 1920, 0);
  for (const side of [-1, 1]) for (let k = 0; k < 5; k++) {
    const along = side * (480 + 320 * k);
    for (const [x, y, id] of [[along, s * 1920, 'LTw0'], [s * 1920, along, 'LTw2']]) {
      if (rnd() < 0.13) {
        for (let i = 0; i < 3; i++) put(pick(['ZRbd', 'ASbr']), x + jitter(150), y + jitter(100), 1.3);
        fire(x, y);
      } else put(id, x, y);
    }
  }
}
// litter and small fires in the streets
for (let i = 0; i < 70; i++) {
  const along = jitter(1750), across = jitter(230);
  const [x, y] = i % 2 ? [along, across] : [across, along];
  if (Math.hypot(x, y) < 250) continue;
  put(pick(['ASbr', 'ZRbs', 'ASbr', 'YOfs']), x, y, 0.8 + rnd());
}
// dead woodland outside the walls, roads left clear
for (let x = -3136; x <= 3136; x += 192) for (let y = -3136; y <= 3136; y += 192)
  if (Math.max(Math.abs(x), Math.abs(y)) >= 2240 && Math.min(Math.abs(x), Math.abs(y)) > 448 && rnd() < 0.3)
    put('Ytsc', x, y);

const { json } = T.warToJson(fs.readFileSync(dir + '/war3map.w3e'));
const w = json.map.width + 1;
const [road, char, dirt, brick] = ['Ysqd', 'Ydtr', 'Ydrt', 'Ybtl'].map(t => json.tilePalette.indexOf(t));
json.groundTexture = json.groundTexture.map((_, n) => {
  const x = json.map.offset.x + (n % w) * 128;
  const y = -(json.map.offset.y + Math.floor(n / w) * 128);   // row 0 is north
  const out = Math.max(Math.abs(x), Math.abs(y));
  if (scorched.some(([a, b, r]) => Math.hypot(x - a, y - b) < r * (0.6 + rnd() * 0.6))) return char;
  if (out < 1920 && Math.min(Math.abs(x), Math.abs(y)) <= 256) return road;
  if (out < 1920) return rnd() < 0.75 ? brick : dirt;
  return rnd() < 0.7 ? dirt : char;
});
fs.writeFileSync('map/burning.w3e', Buffer.from(T.jsonToWar(json).buffer));
const doo = fs.readFileSync(dir + '/war3map.doo');
const head = Buffer.from(doo.subarray(0, 16));
head.writeUInt32LE(doo.readUInt32LE(12) + records.length, 12);
fs.writeFileSync('map/burning.doo', Buffer.concat(
  [head, doo.subarray(16, doo.length - 8), ...records, doo.subarray(doo.length - 8)]));
console.log('objects', records.length);
