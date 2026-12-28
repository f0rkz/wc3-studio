const fs = require('fs');
let s = fs.readFileSync('../siege.lua', 'utf8').replace(/\r/g, '');
const a = s.indexOf('    -- Blacksmith upgrades are lost'), b = s.indexOf('    -- ---------------- militia');
const moved = s.slice(a, b);
s = s.slice(0, a) + s.slice(b);
const at = s.indexOf('    -- ---------------- buildings');
s = s.slice(0, at) + moved + s.slice(at);
if (s.indexOf('function restoreUpgrades') > s.indexOf('function addBuilding') || s.includes('%')) throw new Error('bad result');
fs.writeFileSync('../siege.lua', s.replace(/\n/g, '\r\n'));
