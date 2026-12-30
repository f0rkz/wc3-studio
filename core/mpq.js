// Warcraft III map archives (MPQ v0): read files, and write a copy with files replaced.
const zlib = require('zlib');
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

function openMap(buf) {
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

function find(name) {
  const n = u(24), start = hash(name, 0) % n, a = hash(name, 1), b = hash(name, 2);
  for (let i = 0; i < n; i++) {
    const e = ((start + i) % n) * 16;
    if (hashes.readUInt32LE(e) === a && hashes.readUInt32LE(e + 4) === b) return hashes.readUInt32LE(e + 12);
  }
  return -1;
}
// files: { archiveName: Buffer }. Data is appended uncompressed. A new name takes a free slot in the
// hash table, and the block table moves to the end of the file when it has to grow.
function replace(files) {
  const fresh = Object.keys(files).filter(name => find(name) < 0);
  const list = fresh.length && read('(listfile)');
  if (list) {
    files = { ...files, '(listfile)': Buffer.from(list.toString().trimEnd() + '\r\n' + fresh.join('\r\n') + '\r\n') };
  }
  const h = Buffer.from(hashes), n = u(24);
  let t = Buffer.from(blocks), count = u(28);
  const parts = [buf];
  let end = buf.length;
  for (const [name, data] of Object.entries(files)) {
    let idx = find(name);
    if (idx < 0) {
      const start = hash(name, 0) % n;
      let slot = -1;
      for (let i = 0; i < n && slot < 0; i++) {
        const e = ((start + i) % n) * 16;
        if (h.readUInt32LE(e + 12) >= 0xFFFFFFFE) slot = e;
      }
      if (slot < 0) throw new Error('no free slot in the archive for ' + name);
      idx = count++;
      t = Buffer.concat([t, Buffer.alloc(16)]);
      [hash(name, 1), hash(name, 2), 0, idx].forEach((v, i) => h.writeUInt32LE(v >>> 0, slot + i * 4));
    }
    [end - base, data.length, data.length, 0x81000000]
      .forEach((v, i) => t.writeUInt32LE(v >>> 0, idx * 16 + i * 4));
    parts.push(data); end += data.length;
  }
  const grown = count !== u(28);
  if (grown) parts.push(encrypt(t, hash('(block table)', 3)));
  const res = Buffer.concat(parts);
  if (grown) {
    res.writeUInt32LE(end - base, base + 20);
    res.writeUInt32LE(count, base + 28);
    encrypt(h, hash('(hash table)', 3)).copy(res, base + u(16));
  } else encrypt(t, hash('(block table)', 3)).copy(res, base + u(20));
  res.writeUInt32LE(res.length - base, base + 8);
  return res;
}
return { read, replace };
}
function encrypt(data, key) {
  const d = Buffer.from(data); let seed = 0xEEEEEEEE; key >>>= 0;
  for (let i = 0; i + 4 <= d.length; i += 4) {
    seed = (seed + table[0x400 + (key & 0xFF)]) >>> 0;
    const v = d.readUInt32LE(i);
    d.writeUInt32LE((v ^ (key + seed)) >>> 0, i);
    key = ((((~key << 21) >>> 0) + 0x11111111) | (key >>> 11)) >>> 0;
    seed = (v + seed + (seed << 5) + 3) >>> 0;
  }
  return d;
}
module.exports = { openMap };
