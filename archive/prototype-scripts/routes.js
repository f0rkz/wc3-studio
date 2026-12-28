// Can attackers walk from each spawn to their gate, and do portal pads sit on open ground?
const fs = require('fs');
const b = fs.readFileSync('map/now/war3map.wpm');
const W = b.readUInt32LE(8), H = b.readUInt32LE(12), grid = b.subarray(16);
const cell = (x, y) => [Math.floor((x + 10240) / 32), Math.floor((y + 10240) / 32)];
const open = (i, j) => { for (let a = -1; a <= 1; a++) for (let c = -1; c <= 1; c++) if (grid[(j + c) * W + i + a] & 2) return false; return true; };
function path(from, to) {
  const s = cell(...from), t = cell(...to), seen = new Uint8Array(W * H), q = [s];
  seen[s[1] * W + s[0]] = 1;
  for (let k = 0; k < q.length; k++) {
    const [i, j] = q[k];
    if (Math.abs(i - t[0]) <= 2 && Math.abs(j - t[1]) <= 2) return true;
    for (const [x, y] of [[i+1,j],[i-1,j],[i,j+1],[i,j-1]])
      if (x > 1 && y > 1 && x < W - 2 && y < H - 2 && !seen[y * W + x] && open(x, y)) { seen[y * W + x] = 1; q.push([x, y]); }
  }
  return false;
}
for (const [n, spawn, gate] of [['south',[0,-8200],[64,-5700]], ['north',[0,7350],[64,5700]],
  ['harbour',[-6350,-6100],[-6300,-1856]], ['east',[7700,-576],[6300,-576]]])
  console.log(n.padEnd(8), 'spawn to gate:', path(spawn, gate));
for (const p of [[256,6300],[-256,6300],[-256,6100],[256,6100],[-192,6050],[192,6050],[-320,5950],[320,5950]]) console.log('north spot', p.join(), path([64,5850], p), path([0,7350], p));
const here = [0, -3900];
for (const [n, p] of Object.entries({ 'S in':[-512,-4960], 'N in':[-384,4960], 'H in':[-5560,-2208], 'E in':[5560,-928] }))
  console.log(n, 'pad reachable from the district:', path(here, p));
for (const [n, a, c] of [['S',[256,-6900],[-256,-7100]], ['N',[256,6300],[-256,6300]], ['H',[-6440,-2600],[-6440,-1150]], ['E',[6900,-900],[6900,-250]]])
  console.log(n, 'outside pads walkable to each other:', path(a, c));
for (const [n, x, y] of [['vendor W',-480,-1250], ['vendor E',480,-1250]]) console.log(n, path(here, [x, y]));
