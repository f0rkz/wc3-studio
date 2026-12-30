// The World Editor does not recalculate pathing for terrain made by tools: derive cliff blocking
// from the terrain, and test which places can be reached.
const { TerrainTranslator } = require('wc3maptranslator');

// Returns a copy of war3map.wpm with every cliff face (not a ramp or bridge) made unwalkable.
function blockCliffs(w3e, wpm, bridges = []) {
  const j = TerrainTranslator.warToJson(w3e).json, P = j.map.width + 1, off = j.map.offset;
  const out = Buffer.from(wpm), W = out.readUInt32LE(8), H = out.readUInt32LE(12);
  const n = (x, y) => ((-y - off.y) / 128) * P + (x - off.x) / 128;
  const onBridge = (x, y) => bridges.some(([a, b, dir]) =>
    Math.abs(x - a) <= (dir === 'ew' ? 512 : 256) && Math.abs(y - b) <= (dir === 'ew' ? 256 : 512));
  const west = off.x, south = -(off.y + j.map.height * 128);
  for (let ty = 0; ty < j.map.height; ty++) for (let tx = 0; tx < j.map.width; tx++) {
    const x = west + tx * 128, y = south + ty * 128;
    const c = [n(x, y), n(x + 128, y), n(x, y + 128), n(x + 128, y + 128)];
    if (new Set(c.map(i => j.layerHeight[i])).size === 1) continue;
    if (c.every(i => j.flags[i] & 0x40) || onBridge(x + 64, y + 64)) continue;
    for (let dy = 0; dy < 4; dy++) for (let dx = 0; dx < 4; dx++) {
      const i = tx * 4 + dx, k = ty * 4 + dy;
      if (i < W && k < H) out[16 + k * W + i] |= 0x0A;
    }
  }
  return out;
}

// For each {shut, unreachable} expectation, returns a message when the routes differ from it.
function checkRoutes(wpm, routes, origin = -10240) {
  const W = wpm.readUInt32LE(8), H = wpm.readUInt32LE(12), problems = [];
  const cell = (x, y) => [Math.floor((x - origin) / 32), Math.floor((y - origin) / 32)];
  for (const { shut, unreachable, start } of routes.expect) {
    const g = Buffer.from(wpm.subarray(16));
    for (const name of shut) {
      const [x, y, hw, hh] = routes.gates[name];
      for (let a = x - hw; a < x + hw; a += 32) for (let c = y - hh; c < y + hh; c += 32) {
        const [i, j] = cell(a, c); g[j * W + i] |= 2;
      }
    }
    const open = (i, j) => { for (let a = -1; a <= 1; a++) for (let c = -1; c <= 1; c++) if (g[(j + c) * W + i + a] & 2) return false; return true; };
    const s = cell(...(start || routes.start)), seen = new Uint8Array(W * H), q = [s[1] * W + s[0]];
    seen[q[0]] = 1;
    for (let k = 0; k < q.length; k++) {
      const i = q[k] % W, j = q[k] / W | 0;
      for (const [x, y] of [[i + 1, j], [i - 1, j], [i, j + 1], [i, j - 1]])
        if (x > 2 && y > 2 && x < W - 3 && y < H - 3 && !seen[y * W + x] && open(x, y)) { seen[y * W + x] = 1; q.push(y * W + x); }
    }
    const reached = p => { const [i, j] = cell(...p); for (let a = -3; a <= 3; a++) for (let c = -3; c <= 3; c++) if (seen[(j + c) * W + i + a]) return true; return false; };
    for (const [name, p] of Object.entries(routes.places)) {
      const should = !unreachable.includes(name);
      if (reached(p) !== should) problems.push(`with ${shut.join('+') || 'no'} gates shut, ${name} is ${should ? 'cut off' : 'reachable'}`);
    }
  }
  return problems;
}
module.exports = { blockCliffs, checkRoutes };
