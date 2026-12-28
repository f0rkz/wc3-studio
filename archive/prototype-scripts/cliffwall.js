// Turns stormwind.js into walls.js: a continuous cliff wall with four gate openings.
const fs = require('fs');
let s = fs.readFileSync('stormwind.js', 'utf8');
function swap(from, to, text) {
  const a = s.indexOf(from), b = s.indexOf(to);
  if (a < 0 || b < 0) throw new Error('marker missing: ' + from);
  s = s.slice(0, a) + text + s.slice(b);
}
swap('// ---- walls: walk', '// ---- landmarks', String.raw`
// ---- wall: raised ground, two cliff levels high, with openings for the gates.
// Centres are offset by 64 so each opening is exactly 640 wide on the tile grid.
const GATES = [['LTg1', 64, -5440], ['LTg1', 64, 5440],
  ['LTg3', -6080, -1856], ['LTg3', 6080, -576]];
const BREACH = [6080, 900];
const onWall = (x, y) => wallDist(x, y) <= 160
  && !GATES.some(([id, gx, gy]) => id === 'LTg1'
    ? Math.abs(x - gx) <= 320 && Math.abs(y - gy) < 500
    : Math.abs(y - gy) <= 320 && Math.abs(x - gx) < 500)
  && Math.hypot(x - BREACH[0], y - BREACH[1]) > 420;
for (const [id, gx, gy] of GATES) {
  put(id, gx, gy);
  for (const side of [-448, 448])            // a tower on each side of the gate
    put('YOmb', gx + (id === 'LTg1' ? side : 0), gy + (id === 'LTg3' ? side : 0), 1.3, 256);
}
for (const [x, y] of WALL)
  if (onWall(x, y)) put('YOmb', x, y, 1.25, 256);
for (let k = 0; k < 14; k++)
  put(pick(['ZRbd', 'ASbr']), BREACH[0] + jitter(260), BREACH[1] + jitter(330), 1.3);
fire(BREACH[0] - 200, BREACH[1]); fire(BREACH[0] + 150, BREACH[1] + 250);
`);
s = s.replace('wallDist(x, y) > r + 130', 'wallDist(x, y) > r + 320')
  .replace('[[0, -5440], [5900, -1500], [-6000, -1900], [0, 5440]]',
    '[[0, -5440], [5900, 900], [-6000, -1900], [0, 5440]]')
  .replace('  json.groundTexture[n] = t;', `  if (onWall(x, y)) { json.layerHeight[n] = 4; t = cobble; }
  if (wallDist(x, y) <= 420) json.cliffTexture[n] = 16;   // stone city cliff
  json.groundTexture[n] = t;`)
  .replaceAll('map/storm.w3e', 'map/walls.w3e').replaceAll('map/storm.doo', 'map/walls.doo')
  .replaceAll('map/storm.units', 'map/walls.units');
fs.writeFileSync('walls.js', s);
