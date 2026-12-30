// Loading, checking and building a project. Used by the command line and the MCP server.
const fs = require('fs'), path = require('path'), { execFileSync } = require('child_process');
const { openMap } = require('../../core/mpq');
const { balance, analyse } = require('../../core/luacheck');
const { blockCliffs, checkRoutes } = require('../../core/pathing');
const { abilityFiles } = require('./abilities');
const { unitFiles } = require('./units');

const studio = path.join(__dirname, '..', '..');

function listProjects() {
  return fs.readdirSync(path.join(studio, 'projects'))
    .filter(id => fs.existsSync(path.join(studio, 'projects', id, 'project.json')));
}

function loadProject(id) {
  if (!listProjects().includes(id)) throw new Error('unknown project "' + id + '"; known: ' + listProjects().join(', '));
  const dir = path.join(studio, 'projects', id);
  const file = f => fs.readFileSync(path.join(dir, f));
  return { dir, file, project: JSON.parse(file('project.json')) };
}

const mapName = project => project.fileName + '-v' + project.version + '.w3m';

function mapsFolder() {
  const docs = execFileSync('powershell', ['-NoProfile', '-Command', "[Environment]::GetFolderPath('MyDocuments')"]).toString().trim();
  return path.join(docs, 'Warcraft III', 'Maps');
}

// Assembles and checks a project in memory. Nothing is written.
function assemble(id) {
  const { dir, file, project } = loadProject(id);
  const problems = [];

  // ---- script
  const script = project.script.map(f => file('src/' + f).toString()).join('').replaceAll('{VERSION}', project.version);
  const bal = balance(script).error;
  if (bal) problems.push('Lua: ' + bal);
  if (script.includes('%')) problems.push('Lua: "%" crashes the World Editor on save; use math.fmod');
  const lua = analyse(script);
  if (lua.captures > 60 || lua.locals > 200 || lua.open) problems.push(`Lua: limits exceeded or unbalanced (${lua.captures} captures, ${lua.locals} locals, ${lua.open} open)`);
  const natives = new Set(fs.readFileSync(path.join(studio, 'core/natives.txt'), 'utf8').split(/\r?\n/));
  const defined = new Set([...script.matchAll(/^\s*function\s+(\w+)|^(\w+)\s*=/gm)].map(m => m[1] || m[2]));
  const unknown = lua.globals.filter(g => !natives.has(g) && !defined.has(g) && !/^(gg_|udg_)/.test(g) && !(project.globals || []).includes(g));
  if (unknown.length) problems.push('Lua: undeclared names (missing function?): ' + unknown.join(', '));

  // ---- map files
  const baseBytes = file(project.base), base = openMap(baseBytes);
  const out = {};
  const mapDir = project.mapDir || 'map';       // chapters may share another project's terrain
  const w3e = file(mapDir + '/war3map.w3e');
  out['war3map.w3e'] = w3e;
  out['war3map.doo'] = file(mapDir + '/war3map.doo');
  out['war3map.wpm'] = blockCliffs(w3e, file(mapDir + '/war3map.wpm'), project.bridges);
  if (project.routes) problems.push(...checkRoutes(out['war3map.wpm'], project.routes).map(p => 'Pathing: ' + p));

  // ---- name and description
  const title = `${project.title} v${project.version}`;
  let wts = base.read('war3map.wts').toString();
  const setString = (n, text) => {
    const re = new RegExp('(STRING ' + n + '\\r?\\n(?://[^\\n]*\\n)?\\{\\r?\\n)[^}]*?(\\r?\\n\\})');
    if (!re.test(wts)) return problems.push('Name: string ' + n + ' missing from base map');
    wts = wts.replace(re, (_, a, b) => a + text + b);
  };
  // which strings hold the map's name, players and description depends on how the base map was made
  const [nameId, playersId, descId] = project.strings || [3, 4, 5];
  setString(nameId, title);
  setString(playersId, project.players);
  setString(descId, `v${project.version} playtest. ${project.description}`);
  out['war3map.wts'] = Buffer.from(wts);

  // ---- custom abilities, written as object data files (added to the map if the base has none)
  if (project.abilities) Object.assign(out, abilityFiles(JSON.parse(file(project.abilities))));

  if (project.units) Object.assign(out, unitFiles(project.units));

  // ---- interface overrides (command button places and the like), added to the map if the base has none
  if (project.skin) out['war3mapSkin.txt'] = file(project.skin);

  // ---- any other files to carry inside the map, by the name the game looks for
  for (const [name, source] of Object.entries(project.files || {})) out[name] = file(source);

  // ---- put the script into the trigger data and the compiled Lua
  const wct = base.read('war3map.wct');
  const at = wct.indexOf(project.scriptMarker), end = wct.indexOf(0, at);
  const old = wct.toString('utf8', at, end).replace(/\r/g, '');
  const compiled = base.read('war3map.lua').toString().replace(/\r/g, '');
  if (at < 0 || !compiled.includes(old)) problems.push('Script: header script not found in base map');
  const size = Buffer.alloc(4); size.writeUInt32LE(Buffer.byteLength(script) + 1);
  out['war3map.wct'] = Buffer.concat([wct.subarray(0, at - 4), size, Buffer.from(script), wct.subarray(end)]);
  out['war3map.lua'] = Buffer.from(compiled.replace(old, () => script.replace(/\r/g, '')).replace(/\n/g, '\r\n'));

  return { dir, project, base, out, title, problems };
}

function build(id, { install = false, force = false } = {}) {
  const { dir, project, base, out, title, problems } = assemble(id);
  if (problems.length) return { ok: false, title, problems, written: [], kept: [] };
  const built = base.replace(out);
  const verify = openMap(built);
  for (const [name, data] of Object.entries(out)) if (!verify.read(name).equals(data)) throw new Error('readback differs: ' + name);
  const targets = [path.join(dir, 'builds', mapName(project))];
  if (install) targets.push(path.join(mapsFolder(), mapName(project)));
  const written = [], kept = [];
  for (const target of targets) {
    if (fs.existsSync(target) && !fs.readFileSync(target).equals(built) && !force) { kept.push(target); continue; }
    fs.mkdirSync(path.dirname(target), { recursive: true });
    fs.writeFileSync(target, built);
    written.push(target);
  }
  return { ok: true, title, problems, written, kept };
}

module.exports = { studio, listProjects, loadProject, mapName, mapsFolder, assemble, build };
