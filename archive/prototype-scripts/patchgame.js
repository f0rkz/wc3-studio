const fs = require('fs');
function patch(file, edits) {
  let s = fs.readFileSync(file, 'utf8').replace(/\r/g, '');
  for (const [a, b] of edits) {
    if (!s.includes(a)) throw new Error(file + ' missing: ' + a);
    s = s.split(a).join(b);
  }
  fs.writeFileSync(file, s);
}
patch('rows-part.js', [
  ['function clear(x, y, hw, hd) {', `const PLOTS = [[-960,-1600,320], [960,-1600,256], [-960,-2800,256], [960,-2800,256],
  [-960,-4544,256], [960,-4544,256], [960,-2208,256]];      // must match siege.lua
for (const [x, y, h] of PLOTS) taken.push([x, y, h, h]);
function clear(x, y, hw, hd) {`],
  [`const blocked = (x, y) => isWater(x, y)`,
   `const blocked = (x, y) => PLOTS.some(([a, b, h]) => Math.abs(x - a) < h && Math.abs(y - b) < h) || isWater(x, y)`],
]);
patch('mkrows.js', [
  ['../gates.lua', '../siege.lua'],
  [`s = s.replaceAll('map/walls.'`, `// seal the eastern breach and pave the building plots
sub('&& Math.hypot(x - BREACH[0], y - BREACH[1]) > 420', '');
sub(/for \\(let k = 0; k < 14; k\\+\\+\\)\\n\\s*put\\(pick[^\\n]*\\nfire\\(BREACH[^\\n]*\\n/, '');
sub('  if (onWall(x, y)) {', '  if (PLOTS.some(([a, b, h]) => Math.abs(x - a) <= h && Math.abs(y - b) <= h)) t = pave;\\n  if (onWall(x, y)) {');
s = s.replaceAll('map/walls.'`],
]);
