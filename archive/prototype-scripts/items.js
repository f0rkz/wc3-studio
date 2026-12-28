const fs = require('fs');
const src = fs.readFileSync('slk.js', 'utf8'); eval(src.slice(src.indexOf('function slk'), src.indexOf('const d =')));
const d = slk('data/war3.w3mod__units__itemdata.slk');
for (const id of ['rat9','rde4','rlif','brac','ciri','bgst','belv','rwiz','evtl']) { const r = d.get(id) || {}; console.log(id, 'gold', r.goldcost, 'stockStart', r.stockStart, 'regen', r.stockRegen); }
