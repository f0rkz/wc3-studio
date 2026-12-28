// WC3 Studio MCP server (stdio, JSON-RPC 2.0, no dependencies).
// Anything printed to stdout is protocol; log to stderr only.
const fs = require('fs'), path = require('path'), { spawn, execFileSync } = require('child_process');
const studio = require('./lib/project');
const { preview } = require('./lib/preview');

const GAME = process.env.WC3_PATH || 'C:\\Program Files (x86)\\Warcraft III\\_retail_\\x86_64\\Warcraft III.exe';
let game = null;                                   // the game this server started, and only that one

const gameRunning = () => execFileSync('tasklist', ['/FI', 'IMAGENAME eq Warcraft III.exe', '/NH']).toString().includes('Warcraft III.exe');
const text = value => [{ type: 'text', text: typeof value === 'string' ? value : JSON.stringify(value, null, 2) }];
const projectArg = { type: 'string', description: 'Project id, a folder name under projects/' };
const schema = (properties = {}, required = []) => ({ type: 'object', properties, required, additionalProperties: false });
const withProject = (extra = {}) => schema({ project: projectArg, ...extra }, ['project']);

const tools = {
  list_projects: {
    description: 'List the studio projects with their title and version.',
    inputSchema: schema(),
    run: () => text(studio.listProjects().map(id => {
      const { project } = studio.loadProject(id);
      return { id, title: project.title, version: project.version };
    })),
  },
  get_project: {
    description: 'A project\'s settings (project.json), its folder, source files and built maps.',
    inputSchema: withProject(),
    run: ({ project: id }) => {
      const { dir, project } = studio.loadProject(id);
      const builds = path.join(dir, 'builds');
      return text({ folder: dir, settings: project, builds: fs.existsSync(builds) ? fs.readdirSync(builds) : [] });
    },
  },
  check_project: {
    description: 'Run all checks on a project without writing anything: script structure, undeclared names, map name, and that shut gates seal each level. Does not prove in-game behaviour.',
    inputSchema: withProject(),
    run: ({ project }) => {
      const { title, problems } = studio.assemble(project);
      return text({ ok: !problems.length, title, problems });
    },
  },
  build_project: {
    description: 'Check and build a project into <name>-v<version>.w3m. A different existing map of the same version is kept unless force is true; raise "version" in project.json instead.',
    inputSchema: withProject({
      install: { type: 'boolean', description: 'Also copy to the Warcraft III Maps folder' },
      force: { type: 'boolean', description: 'Replace a different build of the same version' },
    }),
    run: ({ project, install, force }) => text(studio.build(project, { install: install === true, force: force === true })),
  },
  preview_project: {
    description: 'Top-down sketch of the project\'s terrain, doodads and preplaced units (not a game screenshot).',
    inputSchema: withProject(),
    run: ({ project }) => {
      const { base, out } = studio.assemble(project);
      const png = preview(out['war3map.w3e'], out['war3map.doo'], base.read('war3mapUnits.doo'));
      return [{ type: 'image', data: png.toString('base64'), mimeType: 'image/png' }];
    },
  },
  launch_map: {
    description: 'Start Warcraft III windowed on the installed build of the project\'s current version. Opens a window on the user\'s screen. Refuses if the game is already running. Loading takes about two minutes; this does not report whether the map works.',
    inputSchema: withProject(),
    run: ({ project: id }) => {
      const { dir, project } = studio.loadProject(id);
      const installed = path.join(studio.mapsFolder(), studio.mapName(project));
      if (!fs.existsSync(installed)) throw new Error('not installed: run build_project with install: true first');
      if (!fs.existsSync(GAME)) throw new Error('game not found at ' + GAME + ' (set WC3_PATH)');
      if (gameRunning()) throw new Error('Warcraft III is already running; not launching over it');
      const child = spawn(GAME, ['-launch', '-windowmode', 'windowed', '-loadfile', installed], { detached: true, stdio: 'ignore' });
      child.on('error', e => console.error(e.message));
      child.on('exit', () => { if (game === child) game = null; });
      child.unref();
      game = child;
      const built = path.join(dir, 'builds', studio.mapName(project));
      const stale = fs.existsSync(built) && !fs.readFileSync(built).equals(fs.readFileSync(installed));
      return text({ launched: installed, pid: child.pid, warning: stale ? 'the installed map differs from the latest build' : undefined });
    },
  },
  stop_game: {
    description: 'Close the game that launch_map started. Never touches a game the user started.',
    inputSchema: schema(),
    run: () => {
      if (!game) return text('no game started by this server is running');
      game.kill();
      game = null;
      return text('closed');
    },
  },
};

const send = message => process.stdout.write(JSON.stringify({ jsonrpc: '2.0', ...message }) + '\n');

function handle({ id, method, params }) {
  if (id === undefined) return;                                   // notification
  if (method === 'initialize') return send({ id, result: {
    protocolVersion: params?.protocolVersion || '2025-06-18',
    capabilities: { tools: {} },
    serverInfo: { name: 'wc3-studio', version: '0.1.0' },
    instructions: 'Warcraft III map studio. Edit project sources in projects/<id>/, then check, build and launch with these tools. Checks do not prove in-game behaviour.',
  } });
  if (method === 'ping') return send({ id, result: {} });
  if (method === 'tools/list') return send({ id, result: {
    tools: Object.entries(tools).map(([name, { description, inputSchema }]) => ({ name, description, inputSchema })),
  } });
  if (method === 'tools/call') {
    const tool = Object.hasOwn(tools, params?.name) ? tools[params.name] : null;
    if (!tool) return send({ id, error: { code: -32602, message: 'unknown tool ' + params?.name } });
    try { return send({ id, result: { content: tool.run(params.arguments || {}) } }); }
    catch (e) { return send({ id, result: { isError: true, content: text(e.message) } }); }
  }
  send({ id, error: { code: -32601, message: 'unknown method ' + method } });
}

require('readline').createInterface({ input: process.stdin }).on('line', line => {
  if (!line.trim()) return;
  let message;
  try { message = JSON.parse(line); }
  catch { return send({ id: null, error: { code: -32700, message: 'parse error' } }); }
  handle(message);
});
