const fs = require('fs');
let s = fs.readFileSync('lualimits.js', 'utf8').replace(/\r/g, '');
const a = s.indexOf('function use(name) {'), b = s.indexOf('let i = 0, pending');
s = s.slice(0, a) + `const globals = new Set();
function use(name) {
  for (let i = blocks.length - 1; i >= 0; i--) if (blocks[i].vars.includes(name)) return;
  globals.add(name);
}
` + s.slice(b);
s = s.slice(0, s.indexOf('for (const f of funcs.filter')) + "console.log([...globals].sort().join('\\n'));\n";
fs.writeFileSync('luaglobals.js', s);
