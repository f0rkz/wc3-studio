// Puts the current siege.lua into an unpacked map's trigger data and Lua.
const fs = require('fs');
const neu = fs.readFileSync('ramptest.lua', 'utf8');
const wct = fs.readFileSync('map/now/war3map.wct');
const at = wct.indexOf('-- Stormwind Siege'), end = wct.indexOf(0, at);
const old = wct.toString('utf8', at, end).replace(/\r/g, '');
const lua = fs.readFileSync('map/now/war3map.lua', 'utf8').replace(/\r/g, '');
if (at < 0 || !lua.includes(old)) throw new Error('old script not found');
const size = Buffer.alloc(4); size.writeUInt32LE(Buffer.byteLength(neu) + 1);
fs.writeFileSync('map/ramp.wct', Buffer.concat([wct.subarray(0, at - 4), size, Buffer.from(neu), wct.subarray(end)]));
fs.writeFileSync('map/ramp.lua', lua.replace(old, () => neu.replace(/\r/g, '')).replace(/\n/g, '\r\n'));
