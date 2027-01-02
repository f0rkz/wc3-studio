// Look test: Alliance green alpine with snow on the high peaks in the west, Horde canyon in the east, in one map.
//   node projects/two-banners/cliff-test.js   (from the studio root)
const fs = require('fs'), path = require('path');
const { TerrainTranslator } = require('wc3maptranslator');
const { openMap } = require('../../core/mpq');
const { blockCliffs } = require('../../core/pathing');
const { mapsFolder } = require('../../toolkit/lib/project');

const base = openMap(fs.readFileSync(path.join(__dirname, 'base/cliff-test.w3m')));
const t = TerrainTranslator.warToJson(base.read('war3map.w3e')).json;
const w = t.map.width + 1, h = t.map.height + 1;
// summer grass and grassy cliffs are not in the base map's tileset, so they are added here
t.tilePalette.push('Lgrs', 'Lgrd', 'Ldrt');
t.cliffTilePalette.push('CLgr');
const tile = n => t.tilePalette.indexOf(n), cliff = n => t.cliffTilePalette.indexOf(n) * 16;
const pines = [];
const noise = (x, y, s) => Math.sin(x / s + Math.sin(y / s * 1.7)) * Math.cos(y / s * 0.8 + Math.sin(x / s * 1.3));

for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
  const x = t.map.offset.x + i * 128, y = -(t.map.offset.y + j * 128), n = j * w + i;
  const west = x + noise(x, y, 700) * 300 < 0;
  const road = Math.abs(y + 256 - Math.sin(x / 1100) * 420);
  const wob = noise(x, y, 520) * 380 + noise(y, x, 210) * 120;
  let layer = 2;
  // west: massed peaks away from the road; east: mesas cut by narrow gorges
  if (road + wob > 900) layer = road + wob > 1700 ? 6 : 4;
  if (!west && layer > 2 && Math.abs(noise(x, y, 900)) < 0.13) layer = 2;
  const lake = west && Math.hypot(x + 3100, y - 100) + wob / 2 < 620 && road > 330;
  if (lake) layer = 2;
  t.layerHeight[n] = layer;
  t.cliffTexture[n] = cliff(!west ? 'CBde' : layer >= 6 ? 'CNsn' : 'CLgr');
  const p = noise(x, y, 330);
  let g = west ? (p > 0.3 ? 'Lgrd' : 'Lgrs') : (p > 0.3 ? 'Bdsd' : p < -0.35 ? 'Bdrh' : 'Bdsr');
  if (road < 190) g = west ? 'Ldrt' : 'Bdrt';
  if (lake) g = 'Nice';
  // pine stands on open ground in the west, clear of the road, the lake and the buildings
  if (west && layer === 2 && road > 420 && !lake && i % 2 === 0 && j % 2 === 0 && noise(x, y, 410) > 0.25 &&
      Math.hypot(x + 2000, y + 256) > 800) pines.push([x, y]);
  if (layer === 4 && p > 0) g = west ? 'Lgrd' : 'Bflr';
  if (west && layer >= 6) g = p > 0 ? 'Nsnw' : 'Nsnr';
  t.groundTexture[n] = tile(g);
  t.groundHeight[n] = Math.round(8192 + (layer === 2 && road > 260 && !lake ? noise(x, y, 260) * 120 : 0));
}

const w3e = TerrainTranslator.jsonToWar(t).buffer;
const unit = (id, x, y, f) => `    call CreateUnit(Player(0), '${id}', ${x}.0, ${y}.0, ${f}.0)\n`;
let j = base.read('war3map.j').toString();
if (!j.includes('call RunInitializationTriggers(  )')) throw new Error('script marker missing');
j = j.replace('call RunInitializationTriggers(  )',
  'call FogEnable(false)\n    call FogMaskEnable(false)\n' +
  unit('hcas', -2000, -256, 270) + unit('hwtw', -1300, 128, 270) + unit('hfoo', -700, -256, 0) +
  pines.map(([x, y]) => `    call CreateDestructable('LTlt', ${x}.0, ${y}.0, 270.0, 1.0, ${Math.abs(x + y) % 10})\n`).join('') +
  '    call SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, 3200.0, 0.0)\n' +
  unit('ofrt', 2000, -256, 270) + unit('owtw', 1300, 128, 270) + unit('ogru', 700, -256, 180));
const built = base.replace({
  'war3map.w3e': w3e,
  'war3map.wpm': blockCliffs(w3e, Buffer.from(base.read('war3map.wpm'))),
  'war3map.j': Buffer.from(j),
});
fs.mkdirSync(path.join(__dirname, 'builds'), { recursive: true });
for (const f of [path.join(__dirname, 'builds/TwoBanners-clifftest.w3m'), path.join(mapsFolder(), 'TwoBanners-clifftest.w3m')]) {
  fs.writeFileSync(f, built);
  console.log('wrote', f);
}
