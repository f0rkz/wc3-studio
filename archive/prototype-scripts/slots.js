// Gives the saved map four human player slots with start points in the city.
const fs = require('fs');
const START = [[-384, -3904], [-128, -3904], [128, -3904], [384, -3904]];
const need = (ok, what) => { if (!ok) throw new Error(what); };

// war3map.w3i: player count, then one record per player
const w = fs.readFileSync('map/saved/war3map.w3i');
const first = w.indexOf('TRIGSTR_001') - 20;
need(w.readUInt32LE(first - 4) === 1 && w.readUInt32LE(first) === 0 && w.readUInt32LE(first + 4) === 1, 'unexpected player block');
const nameEnd = w.indexOf(0, first + 20) + 1;
const forceAt = nameEnd + 8 + 16;                 // start x,y then four ally masks
need(w.readUInt32LE(forceAt) === 1 && w.readUInt32LE(forceAt + 8) === 0xffffffff, 'unexpected force block');
const head = w.subarray(first + 4, first + 20), tail = w.subarray(nameEnd + 8, forceAt);
const records = START.map(([x, y], i) => {
  const num = Buffer.alloc(4); num.writeUInt32LE(i);
  const pos = Buffer.alloc(8); pos.writeFloatLE(x, 0); pos.writeFloatLE(y, 4);
  return Buffer.concat([num, head, Buffer.from('Player ' + (i + 1) + '\0'), pos, tail]);
});
const count = Buffer.alloc(4); count.writeUInt32LE(4);
fs.writeFileSync('map/mp.w3i', Buffer.concat([w.subarray(0, first - 4), count, ...records, w.subarray(forceAt)]));

// war3mapUnits.doo: one start-location record per player (131 bytes in editor saves)
const u = fs.readFileSync('map/saved/war3mapUnits.doo');
const n = u.readUInt32LE(12);
need(u.length === 16 + n * 131 && u.toString('latin1', 16, 20) === 'sloc', 'unexpected unit records');
const sloc = START.map(([x, y], i) => {
  const r = Buffer.from(u.subarray(16, 147));
  r.writeFloatLE(x, 8); r.writeFloatLE(y, 12); r.writeFloatLE(0, 16);
  r.writeUInt32LE(i, 45);
  if (i) r.writeUInt32LE(200 + i, 115);
  return r;
});
const uhead = Buffer.from(u.subarray(0, 16)); uhead.writeUInt32LE(n + 3, 12);
fs.writeFileSync('map/mp.units', Buffer.concat([uhead, sloc[0], u.subarray(147), ...sloc.slice(1)]));

// war3map.lua and .wct: player setup and the new script
let lua = fs.readFileSync('map/saved/war3map.lua', 'utf8').replace(/\r/g, '');
const script = fs.readFileSync('../siege.lua', 'utf8');
const wct = fs.readFileSync('map/saved/war3map.wct');
const at = wct.indexOf('-- Stormwind Siege'), end = wct.indexOf(0, at);
const old = wct.toString('utf8', at, end).replace(/\r/g, '');
need(lua.includes(old), 'saved script not found in war3map.lua');
lua = lua.replace(old, () => script.replace(/\r/g, ''));
const each = fn => [0, 1, 2, 3].map(fn).join('\n');
const slots = 'function InitCustomPlayerSlots()\n' + each(i => `SetPlayerStartLocation(Player(${i}), ${i})
SetPlayerColor(Player(${i}), ConvertPlayerColor(${i}))
SetPlayerRacePreference(Player(${i}), RACE_PREF_HUMAN)
SetPlayerRaceSkin(Player(${i}), RACE_PREF_RANDOM)
SetPlayerRaceSelectable(Player(${i}), true)
SetPlayerController(Player(${i}), MAP_CONTROL_USER)`) + '\nend\n\nfunction InitCustomTeams()\n'
  + each(i => `SetPlayerTeam(Player(${i}), 0)`) + '\nend\n';
const a = lua.indexOf('function InitCustomPlayerSlots()'), b = lua.indexOf('function main()');
need(a > 0 && b > a, 'player setup not found');
lua = lua.slice(0, a) + slots + '\n' + lua.slice(b);
const sub = (from, to) => { need(lua.includes(from), 'missing ' + from); lua = lua.replace(from, () => to); };
sub('SetPlayers(1)', 'SetPlayers(4)');
sub('DefineStartLocation(0, -4864.0, -6464.0)', START.map(([x, y], i) => `DefineStartLocation(${i}, ${x}.0, ${y}.0)`).join('\n'));
sub('SetPlayerSlotAvailable(Player(0), MAP_CONTROL_USER)', each(i => `SetPlayerSlotAvailable(Player(${i}), MAP_CONTROL_USER)`));
fs.writeFileSync('map/mp.lua', lua.replace(/\n/g, '\r\n'));
const size = Buffer.alloc(4); size.writeUInt32LE(Buffer.byteLength(script) + 1);
fs.writeFileSync('map/mp.wct', Buffer.concat([wct.subarray(0, at - 4), size, Buffer.from(script), wct.subarray(end)]));
