const fs = require('fs');
let w = fs.readFileSync('map/now/war3map.wts', 'utf8');
function set(n, text) {
  const re = new RegExp('(STRING ' + n + '\\r?\\n(?://[^\\n]*\\n)?\\{\\r?\\n)[^}]*?(\\r?\\n\\})');
  if (!re.test(w)) throw new Error('string ' + n + ' not found');
  w = w.replace(re, (_, a, b) => a + text + b);
}
set(3, 'Stormwind Siege v0.9');
set(4, '1-4 (co-op)');
set(5, 'v0.9 playtest. Co-op defence of Stormwind against ten waves of undead. Pick a hero, hold three walled levels, guard homes and citizens, retake overrun districts. Stand still on a portal or gate lever to use it. Type -ready to start the next wave.');
fs.writeFileSync('map/pkg.wts', w);
let s = fs.readFileSync('../siege.lua', 'utf8');
const a = 'say("Defend the city! The first wave';
if (s.split(a).length !== 2) throw new Error('welcome line');
fs.writeFileSync('../siege.lua', s.replace(a, () => 'say("Stormwind Siege v0.9. Defend the city! The first wave'));
