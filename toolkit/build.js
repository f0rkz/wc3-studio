// Builds a project into a new, numbered map and checks it.
//   node toolkit/build.js <project> [--check] [--install] [--force]
//   --check    validate only, write nothing
//   --install  also copy the map to the Warcraft III Maps folder
//   --force    replace an existing, different build of the same version
const { assemble, build } = require('./lib/project');

const args = process.argv.slice(2), flags = new Set(args.filter(a => a.startsWith('--')));
const id = args.find(a => !a.startsWith('--'));
if (!id) throw new Error('usage: node toolkit/build.js <project> [--check] [--install] [--force]');
const result = flags.has('--check') ? assemble(id) : build(id, { install: flags.has('--install'), force: flags.has('--force') });
if (result.problems.length) { console.log('FAILED\n  ' + result.problems.join('\n  ')); process.exit(1); }
console.log('checks passed: ' + result.title);
for (const f of result.written || []) console.log('wrote', f);
for (const f of result.kept || []) console.log('exists with different content, not replaced (raise the version or use --force):', f);
if ((result.kept || []).length) process.exit(2);
