// Counts, per Lua function, the outer locals it captures (limit 60) and its live locals (limit 200).
const src = require('fs').readFileSync(process.argv[2], 'utf8');
const toks = []; let line = 1;
for (const [t] of src.matchAll(/--[^\n]*|"(\\.|[^"\\\n])*"|'(\\.|[^'\\\n])*'|\n|[A-Za-z_]\w*|\d[\w.]*|\.\.\.|\.\.|[=~<>]=|::|\S/g)) {
  if (t === '\n') line++; else if (!t.startsWith('--')) toks.push({ t, line });
}
const funcs = [], main = { name: 'main', line: 1, up: new Set(), max: 0, parent: null };
let fn = main; funcs.push(main);
let blocks = [{ fn: main, vars: [] }];
const live = f => blocks.filter(b => b.fn === f).reduce((n, b) => n + b.vars.length, 0);
const declare = v => { blocks[blocks.length - 1].vars.push(v); fn.max = Math.max(fn.max, live(fn)); };
const open = f => blocks.push({ fn: f || fn, vars: [], isFn: !!f });
const close = () => { const b = blocks.pop(); if (b.isFn) fn = b.fn.parent; };
const KEY = new Set('and break do else elseif end false for function goto if in local nil not or repeat return then true until while'.split(' '));
function use(name) {
  for (let i = blocks.length - 1; i >= 0; i--) if (blocks[i].vars.includes(name)) {
    for (let f = fn; f !== blocks[i].fn; f = f.parent) f.up.add(name);
    return;
  }
}
let i = 0, pending = null, table = 0;
const at = k => toks[i + k] ? toks[i + k].t : '';
function startFunction(name, self) {
  const f = { name, line: toks[i].line, up: new Set(), max: 0, parent: fn };
  funcs.push(f); fn = f; open(f); blocks[blocks.length - 1].fn = f;
  if (self) declare('self');
  i++; // past "("
  while (at(0) !== ')') { if (at(0) !== ',' && at(0) !== '...') declare(at(0)); i++; }
  i++;
}
while (i < toks.length) {
  const t = at(0);
  if (pending && blocks.length === pending.depth && toks[i].line > pending.line && /^(local|if|for|while|return|end|[A-Za-z_]\w*)$/.test(t)) {
    pending.names.forEach(declare); pending = null;
  }
  if (t === 'local' && at(1) === 'function') { declare(at(2)); const n = at(2); i += 3; startFunction(n); continue; }
  if (t === 'local') {
    const names = []; i++; names.push(at(0)); i++;
    while (at(0) === ',') { names.push(at(1)); i += 2; }
    // names become visible after their initialiser; function literals cannot see them
    if (at(0) === '=') pending = { names, depth: blocks.length, line: toks[i].line }; else names.forEach(declare);
    continue;
  }
  if (t === 'function') {
    let name = '(anon)'; i++;
    if (at(0) !== '(') { name = at(0); use(name); i++; while (at(0) === '.' || at(0) === ':') { name += at(0) + at(1); i += 2; } }
    startFunction(name); continue;
  }
  if (t === 'for') {
    const names = []; i++;
    while (at(0) !== '=' && at(0) !== 'in') { if (at(0) !== ',') names.push(at(0)); i++; }
    i++;
    while (at(0) !== 'do') { if (/^[A-Za-z_]/.test(at(0)) && !KEY.has(at(0)) && toks[i - 1].t !== '.') use(at(0)); i++; }
    open(); names.forEach(declare); i++; continue;
  }
  if (t === 'do' || t === 'then' || t === 'repeat') open();
  else if (t === 'else') { close(); open(); }
  else if (t === 'elseif') close();
  else if (t === 'end' || t === 'until') close();
  else if (t === '{') table++;
  else if (t === '}') table--;
  else if (/^[A-Za-z_]/.test(t) && !KEY.has(t)) {
    const prev = i ? toks[i - 1].t : '';
    if (prev !== '.' && prev !== ':' && !(table && at(1) === '=' && (prev === '{' || prev === ','))) use(t);
  }
  i++;
}
for (const f of funcs.filter(f => f.up.size > 45 || f.max > 150)) console.log(f.name, 'line', f.line, 'captures', f.up.size, 'locals', f.max);
console.log('functions', funcs.length, 'worst captures', Math.max(...funcs.map(f => f.up.size)), 'worst locals', Math.max(...funcs.map(f => f.max)), 'unbalanced', blocks.length - 1);
