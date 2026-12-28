// Balance check only: blocks and brackets, ignoring strings and comments.
const src = require('fs').readFileSync(process.argv[2], 'utf8')
  .replace(/--[^\n]*|"(\\.|[^"\\])*"/g, m => m[0] === '"' ? '""' : '');
const stack = [], pair = { ')': '(', '}': '{', ']': '[', end: 'block' };
let line = 1;
for (const [t] of src.matchAll(/\n|\b(function|if|do|end)\b|[(){}\[\]]/g)) {
  if (t === '\n') { line++; continue; }
  if (pair[t]) { const top = stack.pop(); if (!top || top[0] !== pair[t]) { console.log('unbalanced', t, 'line', line); process.exit(1); } }
  else stack.push([/^\w/.test(t) ? 'block' : t, line]);
}
console.log(stack.length ? 'unclosed from line ' + stack.map(s => s[1]).join() : 'blocks and brackets balance');
