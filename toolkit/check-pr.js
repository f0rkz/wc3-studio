// The rules a pull request must meet:
//   node toolkit/check-pr.js versions <base ref>   every map version is MAJOR.MINOR.PATCH, and a changed map's is raised
//   node toolkit/check-pr.js title                 PR_TITLE is a Conventional Commit
const fs = require('fs'), path = require('path');
const { execFileSync } = require('child_process');

const SEMVER = /^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)$/;
const TITLE = /^(feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert)(\([a-z0-9-]+\))?!?: \S.*$/;
const root = path.join(__dirname, '..');
const git = (...args) => execFileSync('git', args, { cwd: root, encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] });

const parts = v => { const p = v.split('.').map(Number); while (p.length < 3) p.push(0); return p; };
const compare = (a, b) => {
  const x = parts(a), y = parts(b);
  for (let i = 0; i < 3; i++) if (x[i] !== y[i]) return x[i] - y[i];
  return 0;
};

// notes and documents do not change the map
const isMapFile = f => !f.includes('/notes/') && !f.endsWith('.md');

function versions(base) {
  const problems = [];
  const changed = git('diff', '--name-only', `${base}...HEAD`).split('\n').filter(Boolean);
  for (const id of fs.readdirSync(path.join(root, 'projects'))) {
    const file = `projects/${id}/project.json`;
    if (!fs.existsSync(path.join(root, file))) continue;
    const now = JSON.parse(fs.readFileSync(path.join(root, file), 'utf8')).version;
    if (!SEMVER.test(now)) { problems.push(`${id}: version "${now}" is not MAJOR.MINOR.PATCH`); continue; }
    if (!changed.some(f => f.startsWith(`projects/${id}/`) && isMapFile(f))) continue;
    let was;
    try { was = JSON.parse(git('show', `${base}:${file}`)).version; } catch { continue; }   // a new project
    // an old two-part version may be rewritten without being raised
    const higher = compare(now, was) > 0 || (!SEMVER.test(was) && compare(now, was) === 0);
    if (!higher) problems.push(`${id}: the map changed, so raise its version above ${was} (it is ${now})`);
  }
  return problems;
}

function title(text) {
  return TITLE.test(text || '') ? [] :
    [`PR title "${text}" should look like "feat: add a quest" or "fix(last-lantern): stack draughts"`];
}

const [what, arg] = process.argv.slice(2);
if (what !== 'versions' && what !== 'title') { console.log('usage: check-pr.js versions <base ref> | title'); process.exit(2); }
const problems = what === 'title' ? title(process.env.PR_TITLE) : versions(arg || 'origin/main');
for (const p of problems) console.log(p);
console.log(problems.length ? `${what}: failed` : `${what}: passed`);
process.exit(problems.length ? 1 : 0);
