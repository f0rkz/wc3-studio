// Builds a project into a new, numbered map and checks it.
//   node toolkit/build.js <project> [--check] [--install] [--force]
//   --check    validate only, write nothing
//   --install  also copy the map to the Warcraft III Maps folder
//   --force    replace an existing build of the same version
const fs = require('fs'), path = require('path'), { execFileSync } = require('child_process');
const { openMap } = require('../core/mpq');
const { balance, analyse } = require('../core/luacheck');
const { blockCliffs, checkRoutes } = require('../core/pathing');

const args = process.argv.slice(2), flags = new Set(args.filter(a => a.startsWith('--')));
const id = args.find(a => !a.startsWith('--'));
if (!id) throw new Error('usage: node toolkit/build.js <project> [--check] [--install] [--force]');
const dir = path.join(__dirname, '..', 'projects', id);
const file = f => fs.readFileSync(path.join(dir, f));
const project = JSON.parse(file('project.json'));
const problems = [];

// ---- script
const script = project.script.map(f => file('src/' + f).toString()).join('').replaceAll('{VERSION}', project.version);
const bal = balance(script).error;
if (bal) problems.push('Lua: ' + bal);
if (script.includes('%')) problems.push('Lua: "%" crashes the World Editor on save; use math.fmod');
const lua = analyse(script);
if (lua.captures > 60 || lua.locals > 200 || lua.open) problems.push(`Lua: limits exceeded or unbalanced (${lua.captures} captures, ${lua.locals} locals, ${lua.open} open)`);
const natives = new Set(fs.readFileSync(path.join(__dirname, '../core/natives.txt'), 'utf8').split(/\r?\n/));
const defined = new Set([...script.matchAll(/^\s*function\s+(\w+)|^(\w+)\s*=/gm)].map(m => m[1] || m[2]));
const unknown = lua.globals.filter(g => !natives.has(g) && !defined.has(g) && !/^(gg_|udg_)/.test(g) && !(project.globals || []).includes(g));
if (unknown.length) problems.push('Lua: undeclared names (missing function?): ' + unknown.join(', '));

// ---- map files
const baseBytes = file(project.base), base = openMap(baseBytes);
const out = {};
const w3e = file('map/war3map.w3e');
out['war3map.w3e'] = w3e;
out['war3map.doo'] = file('map/war3map.doo');
out['war3map.wpm'] = blockCliffs(w3e, file('map/war3map.wpm'), project.bridges);
problems.push(...checkRoutes(out['war3map.wpm'], project.routes).map(p => 'Pathing: ' + p));

// ---- name and description
const title = `${project.title} v${project.version}`;
let wts = base.read('war3map.wts').toString();
const setString = (n, text) => {
  const re = new RegExp('(STRING ' + n + '\\r?\\n(?://[^\\n]*\\n)?\\{\\r?\\n)[^}]*?(\\r?\\n\\})');
  if (!re.test(wts)) return problems.push('Name: string ' + n + ' missing from base map');
  wts = wts.replace(re, (_, a, b) => a + text + b);
};
setString(3, title);
setString(4, project.players);
setString(5, `v${project.version} playtest. ${project.description}`);
out['war3map.wts'] = Buffer.from(wts);

// ---- put the script into the trigger data and the compiled Lua
const wct = base.read('war3map.wct');
const at = wct.indexOf(project.scriptMarker), end = wct.indexOf(0, at);
const old = wct.toString('utf8', at, end).replace(/\r/g, '');
const compiled = base.read('war3map.lua').toString().replace(/\r/g, '');
if (at < 0 || !compiled.includes(old)) problems.push('Script: header script not found in base map');
const size = Buffer.alloc(4); size.writeUInt32LE(Buffer.byteLength(script) + 1);
out['war3map.wct'] = Buffer.concat([wct.subarray(0, at - 4), size, Buffer.from(script), wct.subarray(end)]);
out['war3map.lua'] = Buffer.from(compiled.replace(old, () => script.replace(/\r/g, '')).replace(/\n/g, '\r\n'));

if (problems.length) { console.log('FAILED\n  ' + problems.join('\n  ')); process.exit(1); }
console.log(`checks passed: ${title}`);
if (flags.has('--check')) process.exit(0);

const built = base.replace(out);
const verify = openMap(built);
for (const [name, data] of Object.entries(out)) if (!verify.read(name).equals(data)) throw new Error('readback differs: ' + name);
const name = `${project.fileName}-v${project.version}.w3m`;
const write = target => {
  if (fs.existsSync(target) && !flags.has('--force')) return console.log('exists, not replaced (raise the version or use --force):', target);
  fs.mkdirSync(path.dirname(target), { recursive: true });
  fs.writeFileSync(target, built);
  console.log('wrote', target);
};
write(path.join(dir, 'builds', name));
if (flags.has('--install')) {
  const docs = execFileSync('powershell', ['-NoProfile', '-Command', "[Environment]::GetFolderPath('MyDocuments')"]).toString().trim();
  write(path.join(docs, 'Warcraft III', 'Maps', name));
}
