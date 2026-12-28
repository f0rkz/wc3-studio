// ---- house rows along the streets, gardens and footpaths
const taken = [], houses = [], alleys = [], paths = [], parks = [];
const PLOTS = [[-960,-1600,320], [960,-1600,256], [-960,-2800,256], [960,-2800,256],
  [-960,-4544,256], [960,-4544,256], [960,-2208,256], [-512,-4960,160], [64,-4940,160]];   // must match siege.lua
for (const [x, y, h] of PLOTS) taken.push([x, y, h, h]);
function clear(x, y, hw, hd) {           // sample the whole footprint
  for (let i = -2; i <= 2; i++) for (let j = -2; j <= 2; j++) {
    const a = x + i * hw / 2, b = y + j * hd / 2;
    if (!inWall(a, b) || wallDist(a, b) < 300 || canalDist(a, b) < 490 || onBridge(a, b, 180) || streetDist(a, b) < 205
      || PLAZAS.some(([px, py, p]) => Math.hypot(a - px, b - py) < p)
      || Math.hypot(a + 4400, b + 2400) < 420
      || (a > 500 && a < 2100 && b > 3400 && b < 5200)) return false;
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
const blocked = (x, y) => PLOTS.some(([a, b, h]) => Math.abs(x - a) < h && Math.abs(y - b) < h) || isWater(x, y) || !inWall(x, y) || wallDist(x, y) < 250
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
// can a hero still walk everywhere?
{
  const N = 320, at = k => k * 64 - 10240 + 32, seen = new Uint8Array(N * N), solid = new Uint8Array(N * N);
  for (let i = 0; i < N; i++) for (let j = 0; j < N; j++) {
    const x = at(i), y = at(j);
    solid[j * N + i] = !onBridge(x, y, 0) && (!inWall(x, y) || canalDist(x, y) < 384 || onWall(x, y)
      || houses.some(([a, b, c, d]) => Math.abs(x - a) < c && Math.abs(y - b) < d)
      || trunks.some(([a, b]) => Math.hypot(x - a, y - b) < 80)
      || parks.some(([a, b]) => Math.hypot(x - a, y - b) < 160)) ? 1 : 0;
  }
  const q = [Math.floor((-3900 + 10240) / 64) * N + 160];
  seen[q[0]] = 1;
  for (let k = 0; k < q.length; k++) for (const d of [1, -1, N, -N]) {
    const n = q[k] + d;
    if (!seen[n] && !solid[n]) { seen[n] = 1; q.push(n); }
  }
  const free = solid.reduce((t, v) => t + !v, 0);
  console.log('parks', parks.length, 'paths', paths.length, 'trees in city', trunks.length,
    'open ground reachable', (100 * q.length / free).toFixed(1) + '%');
}
