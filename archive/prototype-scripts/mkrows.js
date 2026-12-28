const fs = require('fs');
let s = fs.readFileSync('walls.js', 'utf8');
function swap(from, to, text) {
  const a = s.indexOf(from), b = s.indexOf(to);
  if (a < 0 || b < 0) throw new Error('marker missing: ' + from);
  s = s.slice(0, a) + text + s.slice(b);
}
swap('// ---- gardens, parks', 'for (let x = -6300', '// ---- forest\n');
swap('const taken = [];', '// ---- damage at the four fronts', fs.readFileSync('rows-part.js', 'utf8'));
const sub = (a, b) => { if (a instanceof RegExp ? !a.test(s) : !s.includes(a)) throw new Error('missing: ' + a); s = s.replace(a, b); };
sub('Math.abs(x-a) < c+64 && Math.abs(y-b) < d+64', 'Math.abs(x-a) < c+24 && Math.abs(y-b) < d+24');
sub('  if (streetDist(x, y) <= 192', '  if (inWall(x, y) && pathDist(x, y) <= 88) t = white;\n  if (streetDist(x, y) <= 192');
// ---- walled canals and stone bridges
sub(/const CANALS = \[[\s\S]*?\];\nconst STREETS = \[[\s\S]*?\];\n/, `const CANALS = [
  [[-5120,1664],[5120,1664]], [[-2176,-4736],[-2176,1664]], [[2176,-4736],[2176,1664]]];
const STREETS = [
  [[0,-5440],[0,5440]], [[-5600,-608],[5700,-608]], [[-5700,-3808],[5500,-3808]],
  [[-5200,3200],[5200,3200]], [[-3808,-5000],[-3808,4900]], [[3808,-4800],[3808,4600]]];
`);
sub(/const isWater = [\s\S]*?\n};\n/, `const channel = (x, y) => (Math.abs(y - 1664) <= 256 && Math.abs(x) <= 5120)
  || (Math.abs(Math.abs(x) - 2176) <= 256 && y >= -4736 && y <= 1664)
  || (Math.abs(y + 6208) <= 256 && Math.abs(x) <= 3456);
const harbour = (x, y) => x < -6600 + 160 * Math.sin(y / 700);
const isWater = (x, y) => harbour(x, y) || channel(x, y);
// [x, y, runs east-west]
const BRIDGES = [[-2176,-608,1], [2176,-608,1], [-2176,-3808,1], [2176,-3808,1],
  [0,1664,0], [-3808,1664,0], [3808,1664,0], [0,-6208,0]];
const onBridge = (x, y, pad) => BRIDGES.some(([a, b, ew]) =>
  Math.abs(x - a) <= (ew ? 512 : 224) + pad && Math.abs(y - b) <= (ew ? 224 : 512) + pad);
`);
sub('if (isWater(x, y)) h = -240;', 'if (harbour(x, y)) h = -240;');
sub('for (let y = -7100; y <= -5900; y += 400)', 'for (let y = -7550; y <= -6950; y += 300)');
sub('// ---- forest', `for (const [x, y, ew] of BRIDGES) {
  put(ew ? 'YT22' : 'YT20', x, y, 1);
  const r = doodads[doodads.length - 1];
  r.writeFloatLE(0, 16); r.writeFloatLE(0, 20);     // deck at bank level, facing 0
}
// ---- forest`);
sub('  if (onWall(x, y)) {', `  if (channel(x, y)) json.layerHeight[n] = 0;              // two cliff levels down
  if (canalDist(x, y) <= 640 || (Math.abs(y + 6208) <= 640 && Math.abs(x) <= 3900)) json.cliffTexture[n] = 16;
  if (!water && (canalDist(x, y) <= 448 || (Math.abs(y + 6208) <= 448 && Math.abs(x) <= 3550))) t = cobble;
  if (onWall(x, y)) {`);
sub('|| isWater(tx, ty)) continue;', '|| isWater(tx, ty) || (Math.abs(ty + 6208) < 480 && Math.abs(tx) <= 3700)) continue;');
// seal the eastern breach and pave the building plots
sub('&& Math.hypot(x - BREACH[0], y - BREACH[1]) > 420', '');
sub(/for \(let k = 0; k < 14; k\+\+\)\n\s*put\(pick[^\n]*\nfire\(BREACH[^\n]*\n/, '');
sub('  if (onWall(x, y)) {', '  if (PLOTS.some(([a, b, h]) => Math.abs(x - a) <= h && Math.abs(y - b) <= h)) t = pave;\n  if (onWall(x, y)) {');
s = s.replaceAll('map/walls.', 'map/rows.').replace("const dir = 'map/storm/';", "const dir = 'map/storm/';");
fs.writeFileSync('rows.js', s);
// carry the fixed gate script into the saved map's trigger data and Lua
const wct = fs.readFileSync('map/latest/war3map.wct');
const at = wct.indexOf('-- Gate test'), end = wct.indexOf(0, at);
const old = wct.toString('utf8', at, end), neu = fs.readFileSync('../siege.lua', 'utf8');
const size = Buffer.alloc(4); size.writeUInt32LE(Buffer.byteLength(neu) + 1);
fs.writeFileSync('map/rows.wct', Buffer.concat([wct.subarray(0, at - 4), size, Buffer.from(neu), wct.subarray(end)]));
const lua = fs.readFileSync('map/latest/war3map.lua', 'utf8');
const norm = t => t.replace(/\r/g, '');
if (!norm(lua).includes(norm(old))) throw new Error('script not found in war3map.lua');
fs.writeFileSync('map/rows.lua', norm(lua).replace(norm(old), () => norm(neu)).replace(/\n/g, '\r\n'));
