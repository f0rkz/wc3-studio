// castle.js -> homes.js: intact city, houses handed to the script as destructible units.
const fs = require('fs');
let s = fs.readFileSync('castle.js', 'utf8');
function sub(re, b) { if (re instanceof RegExp ? !re.test(s) : !s.includes(re)) throw new Error('missing: ' + re); s = s.replace(re, () => b); }
sub('const taken = [], houses = [],', 'const homes = [], taken = [], houses = [],');
sub(/      const near = Math\.min\(\.\.\.FRONTS[^\n]*\n      const broken[^\n]*\n      put\(\(broken \? ruined : ok\)\[roof\], x, y, 1\);\n      if \(broken[^\n]*\n/,
`      // the unit versions of the same houses; front = the doorstep on the street side
      homes.push([x, y, (across ? ['ncb3','ncb4','ncb5'] : ['ncb9','ncba','ncbb'])[roof],
        x - (across ? 0 : side * 190), y - (across ? side * 190 : 0)]);
`);
sub(/\/\/ ---- damage at the four fronts\n[\s\S]*?\n}\n/, '');
sub("put('YScr', -2560, 4416, 1.6); put('YOfr', 0, -900, 1.6);", "put('YSca', -2560, 4416, 1); put('YOfn', 0, -900, 1.6);");
s = s.replace("[-7200,600,'NWsd']", "[-7200,600,'NWsp']").replace("[-6950,-200,'NWrd']", "[-6950,-200,'NWrw']");
s = s.split('map/castle.').join('map/homes.');
s += `fs.writeFileSync('map/homes.list.json', JSON.stringify(homes));\nconsole.log('homes', homes.length);\n`;
fs.writeFileSync('homes.js', s);
