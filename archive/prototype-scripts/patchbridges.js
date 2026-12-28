const fs = require('fs');
function patch(file, edits) {
  let s = fs.readFileSync(file, 'utf8');
  const crlf = s.includes('\r\n'); s = s.replace(/\r/g, '');
  for (const [a, b] of edits) {
    if (!s.includes(a)) throw new Error(file + ' missing: ' + a);
    s = s.replace(a, () => b);
  }
  fs.writeFileSync(file, crlf ? s.replace(/\n/g, '\r\n') : s);
}
// houses in twos and threes
patch('rows-part.js', [
  ['want = 4 + Math.floor(rnd() * 3), roof', 'want = 2 + Math.floor(rnd() * 2), roof'],
  [`        alleys.push({ street`, `        if (rnd() < 0.3) alleys.push({ street`],
  [`        t += 224; run = 0; want = 4 + Math.floor(rnd() * 3); roof = null;`,
   `        t += 384; run = 0; want = 2 + Math.floor(rnd() * 2); roof = null;`],
  ['const gx = ax + sx * (t - 160 + 112), gy = ay + sy * (t - 160 + 112);',
   'const gx = ax + sx * (t - 160 + 192), gy = ay + sy * (t - 160 + 192);'],
  [`canalDist(a, b) < 330`, `canalDist(a, b) < 490 || onBridge(a, b, 180)`],
  // the walkability check must respect canal walls and bridge decks
  [`solid[j * N + i] = !inWall(x, y) || isWater(x, y) || onWall(x, y)`,
   `solid[j * N + i] = !onBridge(x, y, 0) && (!inWall(x, y) || canalDist(x, y) < 384 || onWall(x, y)`],
  [`|| parks.some(([a, b]) => Math.hypot(x - a, y - b) < 160) ? 1 : 0;`,
   `|| parks.some(([a, b]) => Math.hypot(x - a, y - b) < 160)) ? 1 : 0;`],
]);
patch('mkrows.js', [[`s = s.replaceAll('map/walls.'`, `// ---- walled canals and stone bridges
sub(/const CANALS = \\[[\\s\\S]*?\\];\\nconst STREETS = \\[[\\s\\S]*?\\];\\n/, \`const CANALS = [
  [[-5120,1664],[5120,1664]], [[-2176,-4736],[-2176,1664]], [[2176,-4736],[2176,1664]]];
const STREETS = [
  [[0,-5440],[0,5440]], [[-5600,-608],[5700,-608]], [[-5700,-3808],[5500,-3808]],
  [[-5200,3200],[5200,3200]], [[-3808,-5000],[-3808,4900]], [[3808,-4800],[3808,4600]]];
\`);
sub(/const isWater = [\\s\\S]*?\\n};\\n/, \`const channel = (x, y) => (Math.abs(y - 1664) <= 256 && Math.abs(x) <= 5120)
  || (Math.abs(Math.abs(x) - 2176) <= 256 && y >= -4736 && y <= 1664)
  || (Math.abs(y + 6208) <= 256 && Math.abs(x) <= 3456);
const harbour = (x, y) => x < -6600 + 160 * Math.sin(y / 700);
const isWater = (x, y) => harbour(x, y) || channel(x, y);
// [x, y, runs east-west]
const BRIDGES = [[-2176,-608,1], [2176,-608,1], [-2176,-3808,1], [2176,-3808,1],
  [0,1664,0], [-3808,1664,0], [3808,1664,0], [0,-6208,0]];
const onBridge = (x, y, pad) => BRIDGES.some(([a, b, ew]) =>
  Math.abs(x - a) <= (ew ? 512 : 224) + pad && Math.abs(y - b) <= (ew ? 224 : 512) + pad);
\`);
sub('if (isWater(x, y)) h = -240;', 'if (harbour(x, y)) h = -240;');
sub('for (let y = -7100; y <= -5900; y += 400)', 'for (let y = -7550; y <= -6950; y += 300)');
sub('// ---- forest', \`for (const [x, y, ew] of BRIDGES) {
  put(ew ? 'YT22' : 'YT20', x, y, 1);
  const r = doodads[doodads.length - 1];
  r.writeFloatLE(0, 16); r.writeFloatLE(0, 20);     // deck at bank level, facing 0
}
// ---- forest\`);
sub('  if (onWall(x, y)) {', \`  if (channel(x, y)) json.layerHeight[n] = 0;              // two cliff levels down
  if (canalDist(x, y) <= 640 || (Math.abs(y + 6208) <= 640 && Math.abs(x) <= 3900)) json.cliffTexture[n] = 16;
  if (!water && (canalDist(x, y) <= 448 || (Math.abs(y + 6208) <= 448 && Math.abs(x) <= 3550))) t = cobble;
  if (onWall(x, y)) {\`);
s = s.replaceAll('map/walls.'`]]);
patch('mkrows.js', [[`const sub = (a, b) => { if (!s.includes(a)) throw`,
  `const sub = (a, b) => { if (a instanceof RegExp ? !a.test(s) : !s.includes(a)) throw`]]);
patch('../gates.lua', [[`        if id ~= FourCC("LTg1") and id ~= FourCC("LTg3") then return end`,
  `        if id == FourCC("YT20") or id == FourCC("YT22") then
            SetDestructableInvulnerable(d, true)     -- bridges cannot be destroyed
            return
        end
        if id ~= FourCC("LTg1") and id ~= FourCC("LTg3") then return end`]]);
patch('plan.js', [[`if (id === 'LTlt')`, `if (/^YT2/.test(id)) {
    const [w2, h2] = id === 'YT22' ? [20, 9] : [9, 20];
    for (let i = -w2; i <= w2; i++) for (let j = -h2; j <= h2; j++) set(px(x) + i, py(y) + j, [210,180,120]);
  } else if (id === 'LTlt')`]]);
