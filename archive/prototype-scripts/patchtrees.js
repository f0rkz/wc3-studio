const fs = require('fs');
let s = fs.readFileSync('mkrows.js', 'utf8');
s = s.replace("s = s.replaceAll('map/walls.'", () => "sub('|| isWater(tx, ty)) continue;', '|| isWater(tx, ty) || (Math.abs(ty + 6208) < 480 && Math.abs(tx) <= 3700)) continue;');\ns = s.replaceAll('map/walls.'");
fs.writeFileSync('mkrows.js', s);
