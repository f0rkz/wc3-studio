// Grows forest terrain from a short layout: clearings and paths are left open, trees close in
// around them, roads are painted, and set pieces are placed. The same seed gives the same map.
//   node toolkit/terrain.js <project> [layout.json]
// The layout (default projects/<id>/layout.json) names its own output folder; the base map is
// only read. Also writes a labelled preview and checks the layout's routes. Layouts may add rolling
// ground (relief), cliffs (mountains), streams (rivers) and waterfalls (falls).
const fs = require('fs'), path = require('path');
const { TerrainTranslator } = require('wc3maptranslator');
const { loadProject } = require('./lib/project');
const { openMap } = require('../core/mpq');
const { blockCliffs, checkRoutes } = require('../core/pathing');
const { preview } = require('./lib/preview');

const [id, layoutName = 'layout.json'] = process.argv.slice(2);
if (!id) throw new Error('usage: node toolkit/terrain.js <project> [layout.json]');
const { dir, file, project } = loadProject(id);
const layout = JSON.parse(file(layoutName));
const base = openMap(file(project.base));
const terrain = TerrainTranslator.warToJson(base.read('war3map.w3e')).json;
const offset = terrain.map.offset.x, points = terrain.map.width + 1;

// ---- repeatable noise
const hash = (x, y, salt = 0) => {
  let h = Math.imul(x | 0, 374761393) ^ Math.imul(y | 0, 668265263) ^ Math.imul(layout.seed + salt, 1442695041);
  h = Math.imul(h ^ (h >>> 13), 1274126177);
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
};
const smooth = (x, y, size, salt) => {           // 0..1, changing gently over "size" units
  const gx = x / size, gy = y / size, ix = Math.floor(gx), iy = Math.floor(gy);
  const ease = t => t * t * (3 - 2 * t), tx = ease(gx - ix), ty = ease(gy - iy);
  const mix = (a, b, t) => a + (b - a) * t;
  return mix(mix(hash(ix, iy, salt), hash(ix + 1, iy, salt), tx),
    mix(hash(ix, iy + 1, salt), hash(ix + 1, iy + 1, salt), tx), ty);
};

// ---- shapes: signed distance to open ground (negative is inside)
const toSegment = (x, y, [ax, ay], [bx, by]) => {
  const t = Math.max(0, Math.min(1, ((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2 || 1)));
  return Math.hypot(x - ax - t * (bx - ax), y - ay - t * (by - ay));
};
const toPath = (x, y, p) => Math.min(...p.points.slice(1).map((b, i) => toSegment(x, y, p.points[i], b)));
const toClearing = (x, y, c) => Math.hypot(x - c.at[0], y - c.at[1]) - c.radius;
const openness = (x, y) => Math.min(
  ...layout.clearings.map(c => toClearing(x, y, c)),
  ...layout.paths.map(p => toPath(x, y, p) - p.width / 2));
const ragged = (x, y) => openness(x, y) + (smooth(x, y, 420, 1) - 0.5) * layout.raggedness;
const nearGate = (x, y) => layout.gates.some(g => Math.abs(x - g.at[0]) < 448 && Math.abs(y - g.at[1]) < 192);

// ---- land: cliff layers, rolling ground and water
// on a map much larger than the layout, the land beyond its bounds is left flat
const inside = (x, y) => x >= layout.bounds[0] && y >= layout.bounds[1] && x <= layout.bounds[2] && y <= layout.bounds[3];
const falls = layout.falls || [], rivers = layout.rivers || [];
const riverEdge = (x, y) => Math.min(1e9, ...rivers.map(r => toPath(x, y, r) - r.width / 2));
const pathEdge = (x, y) => Math.min(...layout.paths.map(p => toPath(x, y, p) - p.width / 2));
const gateDistance = (x, y) => Math.min(1e9, ...layout.gates.map(g => Math.hypot(x - g.at[0], y - g.at[1])));
const clamp = v => Math.max(0, Math.min(1, v));
const layers = new Array(points * points).fill(2);
const pointX = i => offset + i * 128, pointY = j => -(terrain.map.offset.y + j * 128);
for (let j = 0; j < points; j++) for (let i = 0; i < points; i++) {
  const x = pointX(i), y = pointY(j), n = j * points + i, m = layout.mountains;
  if (m && inside(x, y) && ragged(x, y) > m.clear && openness(x, y) < (m.reach ?? 1e9) && riverEdge(x, y) > 300 && gateDistance(x, y) > 1000) {
    const rise = smooth(x, y, m.size, 20);
    layers[n] += rise > m.high ? 2 : rise > m.low ? 1 : 0;
  }
  // each fall has a ledge behind it, on the far side from where the water lands
  for (const f of falls) {
    const dx = f.from[0] - f.at[0], dy = f.from[1] - f.at[1], len = Math.hypot(dx, dy);
    const behind = ((x - f.at[0]) * dx + (y - f.at[1]) * dy) / len;
    if (behind > 0 && Math.hypot(x - f.at[0] - dx / len * f.ledge, y - f.at[1] - dy / len * f.ledge) < f.ledge * 1.15)
      layers[n] = 2 + f.levels;
  }
}
// built walls: ramparts two cliff levels high along each line
for (const w of layout.walls || []) for (let j = 0; j < points; j++) for (let i = 0; i < points; i++)
  if (toPath(pointX(i), pointY(j), w) <= w.width / 2) layers[j * points + i] = 4;
// dungeons: sealed levels away from the region, solid rock except the rooms and halls listed as open
const buried = (x, y) => (layout.dungeons || []).find(({ rect: [w, s, e, n] }) => x >= w && x <= e && y >= s && y <= n);
for (let j = 0; j < points; j++) for (let i = 0; i < points; i++)
  if (buried(pointX(i), pointY(j))) layers[j * points + i] = openness(pointX(i), pointY(j)) > 16 ? 4 : 2;
// the game has cliff pieces only for neighbours at most two layers apart
for (let changed = true; changed;) {
  changed = false;
  for (let j = 0; j < points; j++) for (let i = 0; i < points; i++) for (let a = -1; a <= 1; a++) for (let b = -1; b <= 1; b++) {
    const k = (j + b) * points + i + a;
    if (i + a >= 0 && i + a < points && j + b >= 0 && j + b < points && layers[j * points + i] > layers[k] + 2) {
      layers[j * points + i] = layers[k] + 2; changed = true;
    }
  }
}
const heights = [], wet = [];
for (let j = 0; j < points; j++) for (let i = 0; i < points; i++) {
  const x = pointX(i), y = pointY(j), n = j * points + i, relief = layout.relief;
  let h = 0;
  if (relief && inside(x, y)) {
    const wild = clamp((ragged(x, y) + 100) / 600);
    h = (smooth(x, y, relief.size, 21) - 0.5) * 2 * (relief.open + (relief.wild - relief.open) * wild)
      + (smooth(x, y, 330, 22) - 0.5) * relief.open;
    for (const hill of relief.hills || [])
      h += hill.height * clamp(1 - Math.hypot(x - hill.at[0], y - hill.at[1]) / hill.radius) ** 1.5;
    h *= clamp((gateDistance(x, y) - 300) / 500);          // gates need level ground
  }
  const edge = riverEdge(x, y);
  if (edge < 260) {
    const ford = pathEdge(x, y) < 40;
    const bed = ford ? -118 : -230;
    const t = clamp((edge + 40) / 260);                    // 0 in the stream, 1 up the bank
    h = bed + (Math.max(h, -30) - bed) * t;
  }
  const flooded = buried(x, y)?.water && layers[n] === 2;
  if (flooded) h = -125;
  heights.push(h); wet.push(edge < 140 || Boolean(flooded));
  terrain.layerHeight[n] = layers[n];
  terrain.groundHeight[n] = Math.round(8192 + h * 4);
  // water stands 90 below the ground level of whatever layer it is on
  terrain.waterHeight[n] = 8192 + (layers[n] - 2) * 512;
  if (wet[n]) terrain.flags[n] |= 0x100;
}
const pointAt = (x, y) => Math.round((-y - terrain.map.offset.y) / 128) * points + Math.round((x - offset) / 128);
const zAt = (x, y) => { const n = pointAt(x, y); return heights[n] + (layers[n] - 2) * 128; };
const onCliff = (x, y) => [[-96, -96], [96, -96], [-96, 96], [96, 96], [0, 0]]
  .map(([a, b]) => layers[pointAt(x + a, y + b)]).some((v, _, all) => v !== all[0]);

// ---- objects: war3map.doo version 13, one 74-byte record each
const records = [];
function place(type, x, y, { variation = 0, angle = 4.712, scale = 1, z = zAt(x, y) } = {}) {
  const r = Buffer.alloc(74);
  r.write(type, 0, 'latin1'); r.writeUInt32LE(variation, 4);
  r.writeFloatLE(x, 8); r.writeFloatLE(y, 12); r.writeFloatLE(z, 16); r.writeFloatLE(angle, 20);
  for (const at of [24, 28, 32]) r.writeFloatLE(scale, at);
  r.write(type, 36, 'latin1');
  r.writeInt32LE(-1, 40); r.writeUInt8(2, 44); r.writeUInt8(100, 45); r.writeInt32LE(-1, 46);
  r.writeInt32LE(-1, 54); r.writeUInt32LE(records.length + 1, 66);
  records.push(r);
}

const scenes = layout.scenes ? require(path.join(dir, layout.scenes))(layout) : [];
const trees = [];
let deadTrees = 0, tallTrees = 0;
const [west, south, east, north] = layout.bounds;
for (let x = west; x <= east; x += 128) for (let y = south; y <= north; y += 128) {
  const d = ragged(x, y);
  // a gate needs a tight frame, so the noise is ignored beside it
  const gated = nearGate(x, y) && openness(x, y) > 0;
  if ((d > 64 || gated) && d < layout.forestDepth && riverEdge(x, y) > 90 && !onCliff(x, y)) {
    const gnarled = hash(x, y, 13) < (y > layout.gloom.north ? layout.gloom.deep : layout.gloom.near);
    // a few stand dead anywhere, and old growth rises in groves, kept back so it hides nothing
    // where the dead hold the land nothing lives, with a ragged edge to it
    const dead = layout.gloom.dead && (hash(x, y, 30) < layout.gloom.dead.share
      || (layout.deadwood || []).some(c => toClearing(x, y, c) + (smooth(x, y, 500, 33) - 0.5) * 900 < 0));
    const g = layout.groves;
    const tall = g && openness(x, y) > g.back && !gated && smooth(x, y, g.size, 31) > g.above;
    const scale = tall ? g.scale[0] + hash(x, y, 32) * (g.scale[1] - g.scale[0]) : 0.9 + hash(x, y, 3) * 0.3;
    place(dead ? layout.gloom.dead.tree : gnarled ? layout.gloom.tree : 'ATtr', x, y,
      { variation: Math.floor(hash(x, y, 2) * 10), scale });
    if (dead) deadTrees++;
    if (tall) tallTrees++;
    trees.push([x, y]);
  }
}
for (const g of layout.gates) place(g.id, g.at[0], g.at[1]);
for (const p of layout.pieces) place(p.id, p.at[0], p.at[1], p);
for (const s of scenes) place(s.id, s.x, s.y, { scale: s.scale });

// greenery gathers at the forest's edge and thins out toward the road
for (let x = west; x <= east; x += 96) for (let y = south; y <= north; y += 96) {
  const jx = x + (hash(x, y, 4) - 0.5) * 80, jy = y + (hash(x, y, 5) - 0.5) * 80, d = ragged(jx, jy);
  if (d > 0 || Math.min(...layout.paths.map(p => toPath(jx, jy, p))) < 140 || nearGate(jx, jy) || riverEdge(jx, jy) < 60) continue;
  // lived-in ground has no loose rocks or shrubs
  if (scenes.some(s => Math.abs(jx - s.x) < 160 && Math.abs(jy - s.y) < 160)) continue;
  if ((layout.tidy || []).some(t => Math.hypot(jx - t.at[0], jy - t.at[1]) < t.radius)) continue;
  const chance = d > -200 ? 0.22 : 0.015;
  if (hash(x, y, 6) > chance) continue;
  const kind = layout.scatter[Math.floor(hash(x, y, 7) * layout.scatter.length)];
  place(kind, jx, jy, { angle: hash(x, y, 8) * 6.283, scale: 0.7 + hash(x, y, 9) * 0.5 });
}

for (const f of falls)
  place('LWw0', f.at[0], f.at[1], { angle: f.angle, scale: f.scale, z: f.z ?? 0 });
// mist lies along the water and in the hollows; bats hang about the wild edges
for (let x = west; x <= east; x += 384) for (let y = south; y <= north; y += 384) {
  const jx = x + (hash(x, y, 14) - 0.5) * 300, jy = y + (hash(x, y, 15) - 0.5) * 300, d = ragged(jx, jy);
  if (d > 500 || nearGate(jx, jy) || onCliff(jx, jy)) continue;
  if (riverEdge(jx, jy) < 250 ? hash(x, y, 16) < 0.5 : d > -100 && hash(x, y, 16) < layout.gloom.mist) place('CObl', jx, jy);
  else if (d > 0 && hash(x, y, 17) < layout.gloom.bats) place('NObt', jx, jy);
}

// ---- ground: dirt road, worn clearings, grass and leaves under the trees
const tile = name => {
  const i = terrain.tilePalette.indexOf(name);
  if (i < 0) throw new Error('tile ' + name + ' is not in the base map palette');
  return i;
};
for (let j = 0; j < points; j++) for (let i = 0; i < points; i++) {
  const n = j * points + i, x = offset + i * 128, y = -(terrain.map.offset.y + j * 128);
  const road = Math.min(...layout.paths.map(p => toPath(x, y, p))) + (smooth(x, y, 300, 10) - 0.5) * 140;
  const d = ragged(x, y), patch = smooth(x, y, 380, 11);
  let t = patch > 0.55 ? 'Alvd' : 'Agrs';                               // forest floor
  if (d < 0) t = patch > 0.62 ? 'Agrd' : patch < 0.3 ? 'Agrs' : 'Adrg';  // open ground
  if (road < 140) t = smooth(x, y, 200, 12) > 0.6 ? 'Adrd' : 'Adrt';
  if (riverEdge(x, y) < 130 && pathEdge(x, y) > 40) t = 'Adrt';            // muddy banks
  if (onCliff(x, y) || (layers[n] > 2 && patch > 0.4)) t = 'Arck';
  const den = buried(x, y);
  if (den) t = layers[n] > 2 ? den.top : den.floor[patch > 0.5 ? 0 : 1];
  // paved ground: yards and squares laid in one stone, edge to edge
  for (const { rect: [w, s, e, v], tile: stone } of layout.paved || [])
    if (x >= w && x <= e && y >= s && y <= v && !onCliff(x, y)) t = stone;
  terrain.groundTexture[n] = tile(t);
  if (layers[n] > 2 || onCliff(x, y)) terrain.cliffTexture[n] = 16;       // rocky cliffs
}

// ---- the same shapes for the map script, so it knows where the open ground is
const list = a => '{ ' + a.map(v => Math.round(v)).join(', ') + ' }';
const open = [...layout.clearings.map(c => list([...c.at, ...c.at, c.radius])),
  ...layout.paths.flatMap(p => p.points.slice(1).map((b, i) => list([...p.points[i], ...b, p.width / 2])))];
fs.writeFileSync(path.join(dir, 'src', 'layout.lua'), `-- Last Lantern
-- Written by toolkit/terrain.js from ${layoutName}; do not edit.
LAYOUT = {
    open = {                       -- segment ax, ay, bx, by and how far around it is open
        ${open.join(',\n        ')}
    },
    places = { ${Object.entries(layout.routes.places).map(([n, at]) => n + ' = ' + list(at)).join(', ')} },
    gates = { ${layout.gates.map(g => list(g.at)).join(', ')} },
}
`);

// ---- write
const out = path.join(dir, layout.out), shots = path.join(dir, 'builds');
fs.mkdirSync(shots, { recursive: true });
fs.mkdirSync(out, { recursive: true });
const written = TerrainTranslator.jsonToWar(terrain);
const w3e = written.buffer;
const head = Buffer.from(base.read('war3map.doo').subarray(0, 16)); head.writeUInt32LE(records.length, 12);
const doo = Buffer.concat([head, ...records, Buffer.alloc(8)]);
const wpm = Buffer.from(base.read('war3map.wpm'));
const W = wpm.readUInt32LE(8), H = wpm.readUInt32LE(12);
for (const [x, y] of trees) {
  const ci = Math.round((x - offset) / 32), cj = Math.round((y - offset) / 32);
  for (let i = ci - 2; i < ci + 2; i++) for (let j = cj - 2; j < cj + 2; j++)
    if (i >= 0 && j >= 0 && i < W && j < H) wpm[16 + j * W + i] |= 0x0A;
}
// nor can dressing that is marked as standing in the way
for (const s of scenes.filter(s => s.solid)) {
  const ci = Math.round((s.x - offset) / 32), cj = Math.round((s.y - offset) / 32);
  for (let i = ci - 1; i < ci + 1; i++) for (let j = cj - 1; j < cj + 1; j++) wpm[16 + j * W + i] |= 0x0A;
}
// deep water cannot be walked; fords stay shallow enough to wade
for (let cj = 0; cj < H; cj++) for (let ci = 0; ci < W; ci++) {
  const x = offset + ci * 32 + 16, y = offset + cj * 32 + 16;
  if (riverEdge(x, y) < 60 && pathEdge(x, y) >= 40) wpm[16 + cj * W + ci] |= 0x0A;
}
fs.writeFileSync(path.join(out, 'war3map.w3e'), w3e);
fs.writeFileSync(path.join(out, 'war3map.doo'), doo);
fs.writeFileSync(path.join(out, 'war3map.wpm'), wpm);

// ---- check and draw
const problems = checkRoutes(blockCliffs(w3e, wpm), layout.routes, offset);
const png = preview(w3e, doo, base.read('war3mapUnits.doo'));
fs.writeFileSync(path.join(shots, 'layout.png'), png);
const size = png.readUInt32BE(16), scale = size / points / 128;
const labels = Object.entries(layout.labels).map(([text, [x, y]]) => {
  const px = (x - offset) * scale, py = (-y - terrain.map.offset.y) * scale;
  return `<text x="${px.toFixed(0)}" y="${py.toFixed(0)}">${text}</text>`;
}).join('\n');
fs.writeFileSync(path.join(shots, 'layout.svg'),
  `<svg xmlns="http://www.w3.org/2000/svg" width="${size}" height="${size}" viewBox="0 0 ${size} ${size}">
<image width="${size}" height="${size}" href="data:image/png;base64,${png.toString('base64')}"/>
<g font-family="sans-serif" font-size="15" font-weight="bold" text-anchor="middle" fill="#fff" stroke="#000" stroke-width="4" paint-order="stroke">
${labels}
</g></svg>`);
console.log(`${deadTrees} dead, ${tallTrees} tall`);
console.log(`${trees.length} trees, ${records.length - trees.length} other objects, written to ${out}`);
console.log(problems.length ? 'ROUTE PROBLEMS\n  ' + problems.join('\n  ') : 'routes check passed');
if (problems.length) process.exit(1);
