// Routes on the pathing map with chosen gates shut.
const fs = require('fs');
const b = fs.readFileSync(process.argv[2]), W = b.readUInt32LE(8), H = b.readUInt32LE(12);
const cell = (x, y) => [Math.floor((x + 10240) / 32), Math.floor((y + 10240) / 32)];
const gates = { south: [64,-5440,320,96], harbour: [-6080,-1856,96,320], east: [6080,-576,96,320], upper: [1856,704,320,96], citadel: [-960,3136,320,96] };
const places = { southSpawn: [0,-8200], harbourSpawn: [-6700,-6100], eastSpawn: [7700,-576], westBarracks: [-960,-4804], vendors: [-480,-1250],
  harbourPad: [-5300,-2208], eastPad: [5300,-928], harbourLever: [-5630,-1206], eastLever: [5630,554], southLever: [-872,-4990],
  upperStreet: [0,2304], canalBand: [-960,1664], church: [-2688,2040], smith: [2688,2350], upperBarracks: [-192,1276],
  citadel: [-960,3900], keep: [0,4200], royal: [768,3452] };
function reach(shut) {
  const g = Buffer.from(b.subarray(16));
  for (const s of shut) { const [x, y, hw, hh] = gates[s]; for (let a = x - hw; a < x + hw; a += 32) for (let c = y - hh; c < y + hh; c += 32) { const [i, j] = cell(a, c); g[j * W + i] |= 2; } }
  const open = (i, j) => { for (let a = -1; a <= 1; a++) for (let c = -1; c <= 1; c++) if (g[(j + c) * W + i + a] & 2) return false; return true; };
  const s = cell(0, -3900), seen = new Uint8Array(W * H), q = [s[1] * W + s[0]];
  seen[q[0]] = 1;
  for (let k = 0; k < q.length; k++) {
    const i = q[k] % W, j = q[k] / W | 0;
    for (const [x, y] of [[i+1,j],[i-1,j],[i,j+1],[i,j-1]])
      if (x > 2 && y > 2 && x < W - 3 && y < H - 3 && !seen[y * W + x] && open(x, y)) { seen[y * W + x] = 1; q.push(y * W + x); }
  }
  return p => { const [i, j] = cell(...p); for (let a = -3; a <= 3; a++) for (let c = -3; c <= 3; c++) if (seen[(j + c) * W + i + a]) return true; return false; };
}
for (const [label, shut] of [['all gates open', []], ['outer gates shut', ['south','harbour','east']], ['upper gate shut', ['upper','citadel']], ['citadel gate shut', ['citadel']]]) {
  const can = reach(shut);
  console.log(label.padEnd(18), 'unreachable:', Object.keys(places).filter(k => !can(places[k])).join(' ') || 'nothing');
}
