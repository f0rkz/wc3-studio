// Flood-fills the editor's pathing map to find what the hero can reach.
const fs = require('fs'), zlib = require('zlib');
const b = fs.readFileSync('map/latest/war3map.wpm');
const W = b.readUInt32LE(8), H = b.readUInt32LE(12), grid = b.subarray(16);
const cell = (x, y) => [Math.floor((x + 10240) / 32), Math.floor((y + 10240) / 32)];
const GATES = [[64,-5440,320,64], [64,5440,320,64], [-6080,-1856,64,320], [6080,-576,64,320]];
function reach(start, gatesShut, plugBreach, clearance) {
  const open = (i, j) => {
    for (let a = -clearance; a <= clearance; a++) for (let c = -clearance; c <= clearance; c++) {
      const x = i + a, y = j + c;
      if (x < 0 || y < 0 || x >= W || y >= H || (grid[y * W + x] & 2)) return false;
    }
    const wx = i * 32 - 10240 + 16, wy = j * 32 - 10240 + 16;
    if (gatesShut && GATES.some(([gx, gy, hx, hy]) => Math.abs(wx - gx) < hx && Math.abs(wy - gy) < hy)) return false;
    if (plugBreach && Math.hypot(wx - 6080, wy - 900) < 700) return false;
    return true;
  };
  const seen = new Uint8Array(W * H), queue = [cell(...start)];
  seen[queue[0][1] * W + queue[0][0]] = 1;
  for (let k = 0; k < queue.length; k++) {
    const [i, j] = queue[k];
    for (const [a, c] of [[1,0],[-1,0],[0,1],[0,-1]]) {
      const x = i + a, y = j + c;
      if (!seen[y * W + x] && open(x, y)) { seen[y * W + x] = 1; queue.push([x, y]); }
    }
  }
  return p => { const [i, j] = cell(...p); return !!seen[j * W + i]; };
}
const places = { plaza: [0,-1500], southSwitch: [64,-4940], northSwitch: [64,4940],
  harbourSwitch: [-5580,-1856], eastSwitch: [5580,-576], cathedral: [-3000,3200+256], keep: [3300,3500],
  mage: [-3800,-600], oldTown: [3800,-600], outsideSouth: [0,-6600], outsideNorth: [64,6200],
  outsideEast: [6900,-576] };
for (const [label, gatesShut, plug] of [['gates open', false, false], ['gates shut, breach plugged', true, true]]) {
  const can = reach([0, -3900], gatesShut, plug, 1);
  console.log(label.padEnd(28), 'CAN:', Object.keys(places).filter(k => can(places[k])).join(' '));
  console.log(''.padEnd(28), 'CANNOT:', Object.keys(places).filter(k => !can(places[k])).join(' ') || '-');
}
