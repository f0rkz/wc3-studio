// Rough terrain for the whole war map, from the agreed drawing.
//   node projects/two-banners/terrain.js        (from the studio root)
// Writes map/ (terrain, pathing, trees, minimap), src/layout.lua and builds/preview.png, and checks
// that every place can be reached.
const fs = require('fs'), path = require('path'), zlib = require('zlib');
const { TerrainTranslator } = require('wc3maptranslator');
const { blockCliffs, checkRoutes } = require('../../core/pathing');

// ---- the drawing: places in drawing pixels, west half only; the east mirrors it
const at = (px, py) => [(px - 340) * 96, (320 - py) * 80];
const mirror = ([px, py]) => [680 - px, py];
const sides = {
  west: { capital: ['Highcrown', [95, 320]], towns: [
    ["Eagle's Rest", [175, 250], [117, 223]], ['Millbrook', [175, 390], [117, 417]],
    ['Stonewatch', [265, 265], [237, 213]], ['Ambergate', [265, 375], [232, 430]],
    ['Frosthollow', [150, 100], [100, 85]], ['Pinecrest', [150, 540], [98, 555]],
    ['Kingsford', [240, 115], [212, 70]], ['Southmere', [240, 525], [205, 572]]] },
  east: { capital: ['Gorehold', mirror([95, 320])], towns: [
    ['Sunscar', [505, 250]], ['Drumrock', [505, 390]], ['Redfang', [415, 265]], ['Dustmoot', [415, 375]],
    ['Ashmaw', [530, 100]], ['Thornpit', [530, 540]], ['Bloodwell', [440, 115]], ["Boar's Hollow", [440, 525]]] },
};
// each Horde town's questing area mirrors its opposite number's
for (const town of sides.east.towns) {
  const twin = sides.west.towns.find(t => t[1][0] === 680 - town[1][0] && t[1][1] === town[1][1]);
  town.push(mirror(twin[2]));
}
const keeps = [['North keep', [340, 120]], ['South keep', [340, 520]]];
const pit = [340, 320];

const westRoads = [
  [[95, 320], [175, 250], [150, 100], [240, 115], [340, 120]],
  [[95, 320], [340, 320]],
  [[95, 320], [175, 390], [150, 540], [240, 525], [340, 520]],
  [[175, 250], [265, 265], [340, 320]],
  [[175, 390], [265, 375], [340, 320]],
];
// dungeon doors, with the town each is reached from
const dungeons = [[[85, 169], [150, 100]], [[215, 309], [175, 250]], [[85, 462], [150, 540]]];
const spurs = [
  ...sides.west.towns.map(([, town, area]) => [town, area]),
  ...dungeons.map(([door, town]) => [town, door]),
];
const roads = [...westRoads, ...spurs];
const allRoads = [...roads, ...roads.map(r => r.map(mirror))].map(r => r.map(p => at(...p)));
// the tunnels: each side digs in behind the other's capital
const tunnels = [
  { name: 'Alliance tunnel', door: [262, 125], from: [240, 115], exit: [622, 265], behind: [585, 320] },
  { name: 'Horde tunnel', door: [418, 515], from: [440, 525], exit: [58, 375], behind: [95, 320] },
];
for (const t of tunnels) allRoads.push([at(...t.from), at(...t.door)], [at(...t.behind), at(...t.exit)]);

const circles = [];
const circle = (p, r) => circles.push([...at(...p), r]);
for (const side of Object.values(sides)) {
  circle(side.capital[1], 3000);
  for (const [, town, area] of side.towns) { circle(town, 1700); circle(area, 1500); }
}
for (const [door] of dungeons) { circle(door, 800); circle(mirror(door), 800); }
for (const t of tunnels) { circle(t.door, 800); circle(t.exit, 800); }
for (const [, p] of keeps) circle(p, 2200);
circle(pit, 4200);

// ---- shapes
const toSegment = (x, y, [ax, ay], [bx, by]) => {
  const t = Math.max(0, Math.min(1, ((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2 || 1)));
  return Math.hypot(x - ax - t * (bx - ax), y - ay - t * (by - ay));
};
const noise = (x, y, s) => Math.sin(x / s + Math.sin(y / s * 1.7)) * Math.cos(y / s * 0.8 + Math.sin(x / s * 1.3));
// the ground is bent before a road is measured, so roads wind instead of running ruler-straight
const roadDistance = (px, py) => {
  const x = px + noise(px, py, 1900) * 520 + noise(py, px, 760) * 160;
  const y = py + noise(py, px, 2300) * 520 + noise(px, py, 870) * 160;
  let best = 1e9;
  for (const r of allRoads) for (let i = 1; i < r.length; i++) best = Math.min(best, toSegment(x, y, r[i - 1], r[i]));
  return best;
};

// ---- the land
const SIZE = 480, P = SIZE + 1, HALF = SIZE * 64, N = P * P;
const pointX = i => -HALF + i * 128, pointY = j => HALF - j * 128;
const layers = new Array(N), open = new Float32Array(N), road = new Float32Array(N);
for (let j = 0; j < P; j++) for (let i = 0; i < P; i++) {
  const x = pointX(i), y = pointY(j), n = j * P + i;
  road[n] = roadDistance(x, y);
  let o = road[n] - 650;
  for (const [cx, cy, r] of circles) o = Math.min(o, Math.hypot(x - cx, y - cy) - r);
  open[n] = o + noise(x, y, 900) * 380 + noise(y, x, 330) * 140;
  const west = x < 0;
  let layer = open[n] < 0 ? 2 : open[n] < 2600 + noise(x, y, 2100) * 1400 ? 4 : 6;
  // the Horde's rock is broken mesa and gorge, not one massif
  // gorges fade out away from the lived-in land, and wander rather than repeat
  const bx = x + noise(y, x, 5300) * 2600 + noise(x, y, 2900) * 900, by = y + noise(x, y, 4700) * 2600;
  if (!west && open[n] > 900 && open[n] < 5200 && Math.abs(noise(bx, by, 2400)) < 0.09) layer = 2;
  layers[n] = layer;
}
// the game has cliff pieces only for neighbours at most two layers apart
for (let changed = true; changed;) {
  changed = false;
  for (let j = 0; j < P; j++) for (let i = 0; i < P; i++) for (let a = -1; a <= 1; a++) for (let b = -1; b <= 1; b++) {
    if (i + a < 0 || i + a >= P || j + b < 0 || j + b >= P) continue;
    const n = j * P + i, k = (j + b) * P + i + a;
    if (layers[n] > layers[k] + 2) { layers[n] = layers[k] + 2; changed = true; }
  }
}

const tiles = ['Ndrt', 'Ndrd', 'Nrck', 'Ngrs', 'Nice', 'Nsnw', 'Nsnr', 'Bdrt', 'Bdrh', 'Bdrr', 'Bdsr', 'Bdsd', 'Bflr', 'Lgrs', 'Lgrd', 'Ldrt'];
const cliffs = ['CBde', 'CNdi', 'CNsn', 'CLgr'];
const t = {
  tileset: 'N', customTileset: true, tilePalette: tiles, cliffTilePalette: cliffs,
  map: { width: SIZE, height: SIZE, offset: { x: -HALF, y: -HALF } },
  groundHeight: [], waterHeight: [], boundaryFlag: [], flags: [], groundTexture: [], groundVariation: [],
  cliffVariation: [], cliffTexture: [], layerHeight: layers,
};
const pines = [], scrub = [];
for (let j = 0; j < P; j++) for (let i = 0; i < P; i++) {
  const x = pointX(i), y = pointY(j), n = j * P + i, layer = layers[n], p = noise(x, y, 430);
  const west = x + noise(x, y, 1500) * 700 < 0, front = Math.abs(x + noise(y, x, 700) * 600) < 1400;
  let g = west ? (p > 0.3 ? 'Lgrd' : 'Lgrs') : p > 0.3 ? 'Bdsd' : p < -0.35 ? 'Bdrh' : 'Bdsr';
  if (front && layer === 2) g = p > 0 ? 'Bdrh' : 'Ldrt';
  if (road[n] < 220 && layer === 2) g = west ? 'Ldrt' : 'Bdrt';
  if (layer === 4) g = west ? (p > 0.2 ? 'Nrck' : 'Lgrd') : p > 0 ? 'Bflr' : 'Bdsd';
  if (layer === 6) g = west ? (p > 0 ? 'Nsnw' : 'Nsnr') : 'Bflr';
  t.groundTexture.push(tiles.indexOf(g));
  t.cliffTexture.push(cliffs.indexOf(!west ? 'CBde' : layer >= 6 ? 'CNsn' : 'CLgr') * 16);
  t.groundHeight.push(Math.round(8192 + (open[n] < -250 && road[n] > 350 ? noise(x, y, 520) * 140 : 0)));
  t.waterHeight.push(8192);
  t.boundaryFlag.push(false);
  t.flags.push(0);
  t.groundVariation.push(Math.abs(i * 7 + j * 13) % 16);
  t.cliffVariation.push(0);
  // trees stand along the foot of the slopes, clear of roads
  if (layer === 2 && open[n] > -420 && open[n] < -160 && road[n] > 450 && !front && i % 2 === 0 && j % 2 === 0) {
    if (west && noise(x, y, 600) > 0.05) pines.push([x, y]);
    else if (!west && noise(x, y, 500) > 0.55) scrub.push([x, y]);
  }
}
const w3e = TerrainTranslator.jsonToWar(t).buffer;

// ---- camp sites: the walkable point on a road nearest to a point of the drawing
const snap = (px, py) => {
  const [tx, ty] = at(px, py);
  let best, score = 1e12;
  for (let j = 0; j < P; j++) for (let i = 0; i < P; i++) {
    const d = Math.hypot(pointX(i) - tx, pointY(j) - ty), n = j * P + i;
    if (d > 2200 || layers[n] !== 2 || road[n] > 300) continue;
    if (d + road[n] < score) { score = d + road[n]; best = [pointX(i), pointY(j)]; }
  }
  if (!best) throw new Error('no road near ' + px + ', ' + py);
  return best;
};
// drawing points of the Alliance side; the Horde's are found the same way on the mirrored roads
const CAMPS = [
  ['near', 124, 296], ['near', 125, 345], ['near', 138, 320],
  ['road', 166, 205], ['road', 160, 150], ['road', 166, 440], ['road', 222, 260], ['road', 222, 372],
];

// ---- the places the script needs
const places = {};
for (const side of Object.values(sides)) {
  places[side.capital[0]] = at(...side.capital[1]);
  for (const [name, town, area] of side.towns) { places[name] = at(...town); places[name + ' area'] = at(...area); }
}
for (const [name, p] of keeps) places[name] = at(...p);
places['The Pit'] = at(...pit);
for (const tn of tunnels) { places[tn.name + ' door'] = at(...tn.door); places[tn.name + ' exit'] = at(...tn.exit); }
const camps = [];
for (const [kind, px, py] of CAMPS) {
  camps.push({ side: 1, kind, at: snap(px, py) });
  camps.push({ side: 2, kind, at: snap(680 - px, py) });
}
camps.forEach((c, i) => places['camp ' + (i + 1)] = c.at);
const routes = { gates: {}, places, start: places.Highcrown, expect: [{ shut: [], unreachable: [] }] };

// ---- pathing: cliffs, then trees
const blank = Buffer.alloc(16 + SIZE * 4 * SIZE * 4);
blank.write('MP3W'); blank.writeUInt32LE(SIZE * 4, 8); blank.writeUInt32LE(SIZE * 4, 12);
const wpm = blockCliffs(w3e, blank);
const trees = [...pines, ...scrub];
const solid = Buffer.from(wpm);
for (const [x, y] of trees) {
  const ci = Math.round((x + HALF) / 32), cj = Math.round((y + HALF) / 32);
  for (let i = ci - 2; i < ci + 2; i++) for (let j = cj - 2; j < cj + 2; j++) solid[16 + j * SIZE * 4 + i] |= 0x0A;
}
const problems = checkRoutes(solid, routes, -HALF);

// ---- pictures: a preview two pixels a tile, and the game's minimap
const colour = { Lgrs: [78, 128, 58], Lgrd: [100, 122, 62], Ldrt: [150, 118, 80], Bdrt: [128, 72, 44], Bdsr: [196, 130, 72],
  Bdsd: [168, 100, 58], Bdrh: [150, 90, 55], Bflr: [120, 70, 48], Nrck: [118, 124, 128], Nsnw: [238, 242, 248], Nsnr: [198, 208, 220] };
const pixel = (i, j) => {
  const n = j * P + i, c = colour[tiles[t.groundTexture[n]]] || [255, 0, 255];
  const edge = layers[n] !== layers[n + 1] || layers[n] !== layers[n + P];
  const shade = edge ? 0.45 : layers[n] === 2 ? 1 : layers[n] === 4 ? 0.78 : 0.95;
  return c.map(v => Math.round(v * shade));
};
const W = SIZE * 2, raw = Buffer.alloc((W * 3 + 1) * W);
for (let py = 0; py < W; py++) for (let px = 0; px < W; px++) raw.set(pixel(px >> 1, py >> 1), py * (W * 3 + 1) + 1 + px * 3);
for (const [x, y] of Object.values(places)) {           // a white dot at each place
  const cx = Math.round((x + HALF) / 64), cy = Math.round((HALF - y) / 64);
  for (let a = -4; a <= 4; a++) for (let b = -4; b <= 4; b++) raw.fill(255, (cy + b) * (W * 3 + 1) + 1 + (cx + a) * 3, (cy + b) * (W * 3 + 1) + 4 + (cx + a) * 3);
}
const chunk = (type, data) => {
  const body = Buffer.concat([Buffer.from(type), data]), out = Buffer.alloc(body.length + 8);
  out.writeUInt32BE(data.length); body.copy(out, 4); out.writeUInt32BE(zlib.crc32(body), body.length + 4);
  return out;
};
const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(W); ihdr.writeUInt32BE(W, 4); ihdr[8] = 8; ihdr[9] = 2;
fs.mkdirSync(path.join(__dirname, 'builds'), { recursive: true });
fs.writeFileSync(path.join(__dirname, 'builds/preview.png'), Buffer.concat([
  Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]));

// BLP1, 256 square, a 6x6x6 colour cube as its palette
const M = 256, blp = Buffer.alloc(156 + 1024 + M * M);
blp.write('BLP1'); blp.writeUInt32LE(1, 4); blp.writeUInt32LE(0, 8); blp.writeUInt32LE(M, 12); blp.writeUInt32LE(M, 16);
blp.writeUInt32LE(5, 20); blp.writeUInt32LE(0, 24);
blp.writeUInt32LE(156 + 1024, 28); blp.writeUInt32LE(M * M, 92);
for (let r = 0; r < 6; r++) for (let g = 0; g < 6; g++) for (let b = 0; b < 6; b++)
  blp.set([b * 51, g * 51, r * 51, 255], 156 + (r * 36 + g * 6 + b) * 4);
for (let y = 0; y < M; y++) for (let x = 0; x < M; x++) {
  const [r, g, b] = pixel(Math.floor(x * SIZE / M), Math.floor(y * SIZE / M)).map(v => Math.round(v / 51));
  blp[156 + 1024 + y * M + x] = r * 36 + g * 6 + b;
}

// ---- trees as doodads
const records = [];
const place = (type, x, y, variation, scale) => {
  const r = Buffer.alloc(74);
  r.write(type, 0, 'latin1'); r.writeUInt32LE(variation, 4);
  r.writeFloatLE(x, 8); r.writeFloatLE(y, 12); r.writeFloatLE(0, 16); r.writeFloatLE(4.712, 20);
  for (const o of [24, 28, 32]) r.writeFloatLE(scale, o);
  r.write(type, 36, 'latin1');
  r.writeInt32LE(-1, 40); r.writeUInt8(2, 44); r.writeUInt8(100, 45); r.writeInt32LE(-1, 46);
  r.writeInt32LE(-1, 54); r.writeUInt32LE(records.length + 1, 66);
  records.push(r);
};
pines.forEach(([x, y], k) => place('LTlt', x, y, k % 10, 0.9 + (k % 4) * 0.1));
scrub.forEach(([x, y], k) => place('BTtw', x, y, k % 10, 0.8 + (k % 4) * 0.1));
const head = Buffer.alloc(16);
head.write('W3do'); head.writeUInt32LE(13, 4); head.writeUInt32LE(11, 8); head.writeUInt32LE(records.length, 12);

const out = path.join(__dirname, 'map');
fs.mkdirSync(out, { recursive: true });
fs.writeFileSync(path.join(out, 'war3map.w3e'), w3e);
fs.writeFileSync(path.join(out, 'war3map.wpm'), solid);
fs.writeFileSync(path.join(out, 'war3map.doo'), Buffer.concat([head, ...records, Buffer.alloc(8)]));
fs.writeFileSync(path.join(out, 'minimap.blp'), blp);

const point = ([x, y]) => '{ ' + x + ', ' + y + ' }';
fs.writeFileSync(path.join(__dirname, 'src/layout.lua'), [
  '-- Written by terrain.js; do not edit.', 'LAYOUT = {', '    places = {',
  ...Object.entries(places).filter(([n]) => !n.startsWith('camp ')).map(([n, p]) => '        [' + JSON.stringify(n) + '] = ' + point(p) + ','),
  '    },', '    camps = {',
  ...camps.map(c => '        { side = ' + c.side + ', kind = "' + c.kind + '", x = ' + c.at[0] + ', y = ' + c.at[1] + ' },'),
  '    },', '}', ''].join('\n'));

console.log(pines.length + ' pines, ' + scrub.length + ' scrub, ' + camps.length + ' camps');
console.log(problems.length ? 'ROUTE PROBLEMS\n  ' + problems.join('\n  ') : 'routes check passed (' + Object.keys(places).length + ' places)');
if (problems.length) process.exit(1);
