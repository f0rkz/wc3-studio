const fs = require('fs');
const src = fs.readFileSync('slk.js', 'utf8'); eval(src.slice(src.indexOf('function slk'), src.indexOf('const d =')));
for (const f of fs.readdirSync('data').filter(f => /itemdata/i.test(f))) {
  const d = slk('data/' + f); const r = d.get('rat9') || {}, s = d.get('rlif') || {};
  console.log(f, 'rat9', r.stockStart, r.stockRegen, 'rlif', s.stockStart, s.stockRegen);
}
