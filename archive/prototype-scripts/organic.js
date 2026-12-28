// Derives city3.js from city2.js: irregular wall outline and scattered housing.
const fs = require('fs');
let s = fs.readFileSync('city2.js', 'utf8');
const swap = (from, to, text) => {
  const a = s.indexOf(from), b = s.indexOf(to);
  if (a < 0 || b < 0) throw new Error('marker missing: ' + from);
  s = s.slice(0, a) + text + s.slice(b);
};
swap('// Damage is worst', "put('BRcr', -1100", String.raw`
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
  && !taken.some(([a, b, c, d]) => Math.abs(x - a) < hw + c + 40 && Math.abs(y - b) < hd + d + 40);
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
    for (let d = 500 + jitter(80); d < 1650; d += 340 + rnd() * 240) {
      const shape = pick(ax ? [SMALL[0], SMALL[0], SMALL[2], SMALL[3]] : [SMALL[1], SMALL[1], SMALL[2], SMALL[3]]);
      const off = 230 + (ax ? shape[1] : shape[0]) + rnd() * 130;
      house(ax ? ax * d : side * off, ay ? ay * d : side * off, shape);
    }
for (let i = 0; i < 900; i++)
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
`);
s = s.replace('out < 2180 ||', 'out < 2400 ||')
  .replace('if (out <= 1792 && side <= 768) t = pave;                        // paved blocks by the roads',
    'if (houses.some(([a, b, c, d]) => Math.abs(x - a) < c + 48 && Math.abs(y - b) < d + 48)) t = pave;')
  .replaceAll('map/city2.', 'map/city3.')
  .replace("console.log('objects', records.length,", "console.log('houses', houses.length, 'objects', records.length,");
fs.writeFileSync('city3.js', s);
