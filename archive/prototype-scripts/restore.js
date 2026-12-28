const fs = require('fs');
const old = fs.readFileSync('map/siege-coop3.lua', 'utf8').replace(/\r/g, '');
const fn = old.slice(old.indexOf('    -- Fallen towers come back'), old.indexOf('    -- ---------------- portals (heroes only'));
let s = fs.readFileSync('../siege.lua', 'utf8').replace(/\r/g, '');
if (s.includes('function raiseTowers') || !s.includes("buildings, towers")) throw new Error('unexpected state');
const mark = '    -- ---------------- portals (heroes only';
if (!s.includes(mark) || s.indexOf("buildings, towers") > s.indexOf(mark)) throw new Error('bad order');
s = s.replace(mark, () => fn + mark);
fs.writeFileSync('../siege.lua', s.replace(/\n/g, '\r\n'));
