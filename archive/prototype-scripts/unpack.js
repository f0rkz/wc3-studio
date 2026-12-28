// Read-only unpacker for .w3m/.w3x (MPQ v0) archives: node unpack.js <map> <outDir>
const fs = require('fs'), path = require('path'), zlib = require('zlib');
const [src, out] = process.argv.slice(2);
const buf = fs.readFileSync(src);
const table = new Uint32Array(0x500);
for (let i = 0, s = 0x00100001; i < 0x100; i++)
  for (let j = i, k = 0; k < 5; k++, j += 0x100) {
    s = (s * 125 + 3) % 0x2AAAAB; const hi = (s & 0xFFFF) << 16;
    s = (s * 125 + 3) % 0x2AAAAB; table[j] = (hi | (s & 0xFFFF)) >>> 0;
  }
function hash(str, type) {
  let a = 0x7FED7FED, b = 0xEEEEEEEE;
  for (const c of str.toUpperCase().replace(/\//g, '\\')) {
    const ch = c.charCodeAt(0);
    a = (table[type * 0x100 + ch] ^ (a + b)) >>> 0;
    b = (ch + a + b + (b << 5) + 3) >>> 0;
  }
  return a;
}
function decrypt(data, key) {
  const d = Buffer.from(data); let seed = 0xEEEEEEEE; key >>>= 0;
  for (let i = 0; i + 4 <= d.length; i += 4) {
    seed = (seed + table[0x400 + (key & 0xFF)]) >>> 0;
    const v = (d.readUInt32LE(i) ^ (key + seed)) >>> 0;
    d.writeUInt32LE(v, i);
    key = ((((~key << 21) >>> 0) + 0x11111111) | (key >>> 11)) >>> 0;
    seed = (v + seed + (seed << 5) + 3) >>> 0;
  }
  return d;
}
const base = buf.indexOf(Buffer.from('MPQ\x1a', 'binary'));
if (base < 0) throw new Error('no MPQ header');
const u = o => buf.readUInt32LE(base + o);
const sectorSize = 512 << buf.readUInt16LE(base + 14);
const readTable = (pos, n, name) =>
  decrypt(buf.subarray(base + pos, base + pos + n * 16), hash(name, 3));
const hashes = readTable(u(16), u(24), '(hash table)');
const blocks = readTable(u(20), u(28), '(block table)');
function unsector(data, expect, flags) {
  if (data.length >= expect) return data;
  if (flags & 0x100) throw new Error('imploded sector not supported');
  if (data[0] !== 2) throw new Error('unsupported compression ' + data[0]);
  return zlib.inflateSync(data.subarray(1));
}
function read(name) {
  const n = u(24), start = hash(name, 0) % n, a = hash(name, 1), b = hash(name, 2);
  for (let i = 0; i < n; i++) {
    const e = ((start + i) % n) * 16, idx = hashes.readUInt32LE(e + 12);
    if (idx === 0xFFFFFFFF) return null;
    if (hashes.readUInt32LE(e) !== a || hashes.readUInt32LE(e + 4) !== b) continue;
    const pos = blocks.readUInt32LE(idx * 16), csize = blocks.readUInt32LE(idx * 16 + 4);
    const size = blocks.readUInt32LE(idx * 16 + 8), flags = blocks.readUInt32LE(idx * 16 + 12);
    let raw = buf.subarray(base + pos, base + pos + csize);
    let key = hash(name.split('\\').pop(), 3);
    if (flags & 0x20000) key = ((key + pos) ^ size) >>> 0;
    const enc = flags & 0x10000;
    if (flags & 0x01000000) {
      if (enc) raw = decrypt(raw, key);
      return (flags & 0x300) ? unsector(raw, size, flags) : raw;
    }
    if (!(flags & 0x300)) {
      const parts = [];
      for (let s = 0; s * sectorSize < size; s++) {
        const p = raw.subarray(s * sectorSize, (s + 1) * sectorSize);
        parts.push(enc ? decrypt(p, key + s) : p);
      }
      return Buffer.concat(parts);
    }
    const count = Math.ceil(size / sectorSize);
    let offs = raw.subarray(0, (count + 1 + (flags & 0x04000000 ? 1 : 0)) * 4);
    if (enc) offs = decrypt(offs, key - 1);
    const parts = [];
    for (let s = 0; s < count; s++) {
      let p = raw.subarray(offs.readUInt32LE(s * 4), offs.readUInt32LE(s * 4 + 4));
      if (enc) p = decrypt(p, key + s);
      parts.push(unsector(p, Math.min(sectorSize, size - s * sectorSize), flags));
    }
    return Buffer.concat(parts);
  }
  return null;
}
const list = read('(listfile)');
const names = list ? list.toString().split(/\r?\n/).filter(Boolean) : [];
fs.mkdirSync(out, { recursive: true });
for (const name of names) {
  const data = read(name);
  const safe = name.replace(/[\\/]/g, '__');
  if (data) { fs.writeFileSync(path.join(out, safe), data);
    console.log(name, data.length, data.subarray(0, 12).toString('hex')); }
}

// Optional: node unpack.js <map> <outDir> <name> <newFile> <outMap>
// Writes a NEW map with one file replaced (appended uncompressed).
const [name, newFile, outMap] = process.argv.slice(4);
if (outMap) {
  const n = u(24), start = hash(name, 0) % n, a = hash(name, 1), b = hash(name, 2);
  let idx = -1;
  for (let i = 0; i < n && idx < 0; i++) {
    const e = ((start + i) % n) * 16;
    if (hashes.readUInt32LE(e) === a && hashes.readUInt32LE(e + 4) === b)
      idx = hashes.readUInt32LE(e + 12);
  }
  if (idx < 0) throw new Error(name + ' not in archive');
  const data = fs.readFileSync(newFile);
  const res = Buffer.concat([buf, data]);
  const t = Buffer.from(blocks);
  [buf.length - base, data.length, data.length, 0x81000000]
    .forEach((v, i) => t.writeUInt32LE(v >>> 0, idx * 16 + i * 4));
  let seed = 0xEEEEEEEE, key = hash('(block table)', 3);
  for (let i = 0; i < t.length; i += 4) {
    seed = (seed + table[0x400 + (key & 0xFF)]) >>> 0;
    const v = t.readUInt32LE(i);
    t.writeUInt32LE((v ^ (key + seed)) >>> 0, i);
    key = ((((~key << 21) >>> 0) + 0x11111111) | (key >>> 11)) >>> 0;
    seed = (v + seed + (seed << 5) + 3) >>> 0;
  }
  t.copy(res, base + u(20));
  res.writeUInt32LE(res.length - base, base + 8);
  fs.writeFileSync(outMap, res, { flag: 'wx' });   // never overwrites
  console.log('wrote', outMap);
}
