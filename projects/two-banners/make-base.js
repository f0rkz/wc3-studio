// Makes base/base.w3m from The Last Lantern's 480x480 Lua map: eight players in two forces, and our
// own script header. Terrain, pathing and doodads come from terrain.js at build time.
//   node projects/two-banners/make-base.js
const fs = require('fs'), path = require('path');
const { openMap } = require('../../core/mpq');
const source = openMap(fs.readFileSync(path.join(__dirname, '../last-lantern/base/region.w3m')));

const ALLIANCE = [[-23520, -512], [-23264, -512], [-23008, -512], [-22752, -512]];
const HORDE = ALLIANCE.map(([x, y]) => [-x, y]);
const starts = [...ALLIANCE, ...HORDE];

const int = v => { const b = Buffer.alloc(4); b.writeInt32LE(v | 0); return b; };
const str = s => Buffer.from(s + '\0');
const float = v => { const b = Buffer.alloc(4); b.writeFloatLE(v); return b; };
const trig = n => 'TRIGSTR_' + String(n).padStart(3, '0');

// ---- map info: players and forces
const w3i = Buffer.from(source.read('war3map.w3i'));
const first = w3i.indexOf('TRIGSTR_005') - 20, count = w3i.readInt32LE(first - 4);
if (count !== 4) throw new Error('unexpected player records');
let p = first;
const records = [];
for (let i = 0; i < count; i++) {
  const head = w3i.subarray(p, p + 20);
  const nameEnd = w3i.indexOf(0, p + 20) + 1;
  records.push({ head: Buffer.from(head), tail: Buffer.from(w3i.subarray(nameEnd + 8, nameEnd + 24)) });
  p = nameEnd + 24;
}
const forces = w3i.readInt32LE(p);
let q = p + 4;
for (let i = 0; i < forces; i++) q = w3i.indexOf(0, q + 8) + 1;
const players = starts.map(([x, y], i) => {
  const head = Buffer.from(records[i % 4].head);
  head.writeInt32LE(i, 0);
  head.writeInt32LE(i < 4 ? 1 : 2, 8);       // human, orc
  return Buffer.concat([head, str(trig(i < 4 ? 5 + i : 6 + i)), float(x), float(y), Buffer.alloc(16)]);
});
const front = Buffer.from(w3i.subarray(0, first - 4));
const size = front.indexOf(Buffer.from([0xd4, 1, 0, 0, 0xd4, 1, 0, 0]));
front.writeUInt32LE(front.readUInt32LE(size + 8) | 0x60, size + 8);     // fixed player settings, custom forces
front[size + 12] = 'N'.charCodeAt(0);
const newInfo = Buffer.concat([front, int(8), ...players,
  int(2), int(0x0b), int(0x0f), str(trig(9)), int(0x0b), int(0xf0), str(trig(14)), w3i.subarray(q)]);

// ---- start locations
const units = source.read('war3mapUnits.doo');
const length = (units.length - 16) / units.readInt32LE(12);
const head = Buffer.from(units.subarray(0, 16)); head.writeInt32LE(8, 12);
const locations = starts.map(([x, y], i) => {
  const r = Buffer.from(units.subarray(16, 16 + length));
  r.writeFloatLE(x, 8); r.writeFloatLE(y, 12); r.writeInt32LE(i, 45);
  return r;
});

// ---- the strings
const text = {};
['Two Banners', '1-8 (4v4)', 'Alliance against Horde.', 'Unknown'].forEach((s, i) => text[i + 1] = s);
for (let i = 0; i < 4; i++) { text[5 + i] = 'Alliance ' + (i + 1); text[10 + i] = 'Horde ' + (i + 1); }
text[9] = 'Alliance'; text[14] = 'Horde';
const wts = Object.entries(text).map(([n, s]) => `STRING ${n}\r\n{\r\n${s}\r\n}\r\n`).join('\r\n');

// ---- the script: player setup, with the custom header the build replaces
const HEADER = '-- Two Banners';
const ids = [0, 1, 2, 3, 4, 5, 6, 7];
const slot = i => [
  `SetPlayerStartLocation(Player(${i}), ${i})`,
  `ForcePlayerStartLocation(Player(${i}), ${i})`,
  `SetPlayerColor(Player(${i}), ConvertPlayerColor(${[1, 9, 2, 3, 0, 5, 6, 4][i]}))`,
  `SetPlayerRacePreference(Player(${i}), RACE_PREF_${i < 4 ? 'HUMAN' : 'ORC'})`,
  `SetPlayerRaceSelectable(Player(${i}), false)`,
  `SetPlayerController(Player(${i}), MAP_CONTROL_USER)`,
].join('\n');
const bounds = source.read('war3map.lua').toString().replace(/\r/g, '').match(/function main\(\)[\s\S]*?\nend/)[0];
const lua = [HEADER, 'function InitCustomPlayerSlots()', ...ids.map(slot), 'end', '',
  'function InitCustomTeams()', ...ids.map(i => `SetPlayerTeam(Player(${i}), ${i < 4 ? 0 : 1})`), 'end', '',
  bounds, '', 'function config()', 'SetMapName("TRIGSTR_001")', 'SetMapDescription("TRIGSTR_003")',
  'SetPlayers(8)', 'SetTeams(2)', 'SetGamePlacement(MAP_PLACEMENT_USE_MAP_SETTINGS)',
  ...starts.map(([x, y], i) => `DefineStartLocation(${i}, ${x}.0, ${y}.0)`),
  'InitCustomPlayerSlots()', ...ids.map(i => `SetPlayerSlotAvailable(Player(${i}), MAP_CONTROL_USER)`),
  'InitCustomTeams()', 'end', ''].join('\n');

const wct = source.read('war3map.wct');
const at = wct.indexOf('-- Last Lantern'), end = wct.indexOf(0, at);
const length4 = Buffer.alloc(4); length4.writeUInt32LE(HEADER.length + 1);

const out = {
  'war3map.w3i': newInfo,
  'war3mapUnits.doo': Buffer.concat([head, ...locations]),
  'war3map.wts': Buffer.from('\ufeff' + wts),
  'war3map.wct': Buffer.concat([wct.subarray(0, at - 4), length4, Buffer.from(HEADER), wct.subarray(end)]),
  'war3map.lua': Buffer.from(lua.replace(/\n/g, '\r\n')),
  'war3map.shd': Buffer.alloc(source.read('war3map.shd').length),
  'war3map.mmp': Buffer.alloc(8),
};
const preview = path.join(__dirname, 'map/minimap.blp');
if (fs.existsSync(preview)) out['war3mapMap.blp'] = fs.readFileSync(preview);
fs.mkdirSync(path.join(__dirname, 'base'), { recursive: true });
fs.writeFileSync(path.join(__dirname, 'base/base.w3m'), source.replace(out));
console.log('wrote base/base.w3m');
