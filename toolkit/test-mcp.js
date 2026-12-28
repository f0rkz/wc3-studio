// Talks to the server over stdio the way a client does. Never launches the game.
//   node toolkit/test-mcp.js [preview.png]
const { spawn } = require('child_process'), fs = require('fs'), path = require('path'), assert = require('assert');
const server = spawn(process.execPath, [path.join(__dirname, 'mcp-server.js')], { stdio: ['pipe', 'pipe', 'inherit'] });
const waiting = new Map();
require('readline').createInterface({ input: server.stdout }).on('line', l => { const m = JSON.parse(l); waiting.get(m.id)?.(m); });
let next = 0;
const rpc = (method, params) => new Promise(done => {
  const id = ++next; waiting.set(id, done);
  server.stdin.write(JSON.stringify({ jsonrpc: '2.0', id, method, params }) + '\n');
});
const call = async (name, args = {}) => (await rpc('tools/call', { name, arguments: args })).result;
const json = r => JSON.parse(r.content[0].text);

(async () => {
  assert.equal((await rpc('initialize', { protocolVersion: '2025-06-18' })).result.serverInfo.name, 'wc3-studio');
  const names = (await rpc('tools/list')).result.tools.map(t => t.name);
  console.log('tools:', names.join(', '));
  const project = json(await call('list_projects'))[0].id;
  assert.ok(json(await call('get_project', { project })).settings.version);
  assert.deepEqual(json(await call('check_project', { project })).problems, []);
  assert.equal(json(await call('build_project', { project })).ok, true);
  const image = (await call('preview_project', { project })).content[0];
  assert.equal(image.type, 'image');
  if (process.argv[2]) fs.writeFileSync(process.argv[2], Buffer.from(image.data, 'base64'));
  assert.equal((await call('check_project', { project: '../..' })).isError, true);
  assert.equal((await call('stop_game')).content[0].text, 'no game started by this server is running');
  assert.ok((await rpc('tools/call', { name: 'constructor' })).error);
  assert.ok((await rpc('nope')).error);
  console.log('all MCP checks passed');
  server.stdin.end();
})().catch(e => { console.error(e); server.kill(); process.exit(1); });
