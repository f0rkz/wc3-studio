// Read-only reader for the game's CASC storage (local indices + TVFS root).
// node casc.js <installDir> <outDir> <regex>   extracts matching files.
const fs = require('fs'), path = require('path'), zlib = require('zlib');
const [root, out, pattern] = process.argv.slice(2);
const info = fs.readFileSync(path.join(root, '.build.info'), 'utf8').trim().split(/\r?\n/);
const cols = info[0].split('|').map(c => c.split('!')[0]);
const rows = info.slice(1).map(l => l.split('|'));
const key = (rows.find(r => r[cols.indexOf('Active')] === '1') || rows[0])[cols.indexOf('Build Key')];
const cfg = fs.readFileSync(path.join(root, 'Data/config', key.slice(0, 2), key.slice(2, 4), key), 'utf8');
const data = path.join(root, 'Data/data');
const index = new Map(), newest = {};
for (const f of fs.readdirSync(data).filter(f => f.endsWith('.idx')).sort())
  newest[f.slice(0, 2)] = f;
for (const f of Object.values(newest)) {
  const b = fs.readFileSync(path.join(data, f));
  const at = (8 + b.readUInt32LE(0) + 15) & ~15;
  for (let p = at + 8, end = p + b.readUInt32LE(at); p + 18 <= end; p += 18) {
    const v = b.readUInt8(p + 9) * 2 ** 32 + b.readUInt32BE(p + 10);
    index.set(b.toString('hex', p, p + 9), { file: Math.floor(v / 2 ** 30), off: v % 2 ** 30, size: b.readUInt32LE(p + 14) });
  }
}
const handles = {};
function load(ekey) {
  const e = index.get(ekey);
  if (!e) return null;
  const fd = handles[e.file] ??= fs.openSync(path.join(data, 'data.' + String(e.file).padStart(3, '0')), 'r');
  const raw = Buffer.alloc(e.size);
  fs.readSync(fd, raw, 0, e.size, e.off);
  const b = raw.subarray(30);
  if (b.toString('latin1', 0, 4) !== 'BLTE') throw new Error('not BLTE');
  const head = b.readUInt32BE(4), parts = [];
  const decode = c => {
    if (c[0] === 0x4E) return c.subarray(1);
    if (c[0] === 0x5A) return zlib.inflateSync(c.subarray(1));
    throw new Error('unsupported chunk type ' + c[0]);
  };
  if (!head) return decode(b.subarray(8));
  let p = head;
  for (let i = 0; i < b.readUIntBE(9, 3); i++) {
    const n = b.readUInt32BE(12 + i * 24);
    parts.push(decode(b.subarray(p, p + n))); p += n;
  }
  return Buffer.concat(parts);
}
const nested = new Set([...cfg.matchAll(/^vfs-\d+ = \w+ (\w+)/gm)].map(m => m[1].slice(0, 18)));
const files = new Map();
function walk(t, prefix) {
  const ks = t[6], pathAt = t.readInt32BE(12), pathLen = t.readInt32BE(16);
  const vfsAt = t.readInt32BE(20), cftAt = t.readInt32BE(28), cftLen = t.readInt32BE(32);
  const w = cftLen > 0xFFFFFF ? 4 : cftLen > 0xFFFF ? 3 : cftLen > 0xFF ? 2 : 1;
  (function range(p, end, base) {
    let cur = base;
    while (p < end) {
      let pre = '', name = '', post = '', value = null;
      if (t[p] === 0) { pre = '\\'; p++; }
      if (p < end && t[p] !== 0xFF) { const n = t[p++]; name = t.toString('utf8', p, p + n); p += n; }
      if (p < end && t[p] === 0) { post = '\\'; p++; }
      if (p < end) { if (t[p] === 0xFF) { value = t.readUInt32BE(p + 1); p += 5; } else post = '\\'; }
      cur += pre + name + post;
      if (value === null) continue;
      if (value >= 0x80000000) {
        const n = value - 0x80000000 - 4;
        range(p, p + n, cur); p += n;
      } else {
        const v = vfsAt + value;
        if (t[v] === 1) {
          const c = cftAt + t.readUIntBE(v + 9, w);
          const ekey = t.toString('hex', c, c + ks);
          if (nested.has(ekey)) walk(load(ekey), cur + ':');
          else files.set(cur.toLowerCase(), ekey);
        }
      }
      cur = base;
    }
  })(pathAt, pathAt + pathLen, prefix);
}
walk(load(cfg.match(/^vfs-root = \w+ (\w+)/m)[1].slice(0, 18)), '');
console.log('files in storage', files.size);
const re = new RegExp(pattern, 'i');
fs.mkdirSync(out, { recursive: true });
let n = 0, missing = 0;
for (const [name, ekey] of files) if (re.test(name)) {
  const d = load(ekey);
  if (!d) { missing++; continue; }
  fs.writeFileSync(path.join(out, name.replace(/[\\:]/g, '__')), d); n++;
}
console.log('extracted', n, 'not local', missing);
