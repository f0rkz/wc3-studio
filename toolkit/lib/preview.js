// Top-down PNG of a map from its terrain, doodads and units. A layout sketch, not a game screenshot.
const zlib = require('zlib');
const { TerrainTranslator: T } = require('wc3maptranslator');

function preview(w3e, doo, units) {
  const { json } = T.warToJson(w3e);
  const w = json.map.width + 1, S = 8, W = w * S;
  const rgb = Buffer.alloc(W * W * 3);
  const set = (x, y, c) => { if (x >= 0 && y >= 0 && x < W && y < W) rgb.set(c, (y * W + x) * 3); };
  const colour = { Adrt: [150,115,75], Adrd: [125,95,65], Adrg: [95,90,55], Agrs: [65,100,55], Agrd: [85,95,55], Alvd: [55,75,40],
    Ydrt: [120,100,70], Ydtr: [70,55,45], Ybtl: [150,130,120], Ysqd: [190,185,170],
    Ygsb: [85,125,60], Ywmb: [230,228,215] };
  json.groundTexture.forEach((t, n) => {
    let c = colour[json.tilePalette[t]] || [100,100,100];
    const h = (json.groundHeight[n] - 8192) / 4 + (json.layerHeight[n] - 2) * 320, shade = 1 + h / 1200;
    c = json.flags[n] & 0x100 ? [60,110,170] : c.map(v => Math.min(255, v * shade));
    for (let i = 0; i < S; i++) for (let j = 0; j < S; j++) set((n % w) * S + i, Math.floor(n / w) * S + j, c);
  });
  const px = v => Math.round((v - json.map.offset.x) / 128 * S);
  const py = v => Math.round((-v - json.map.offset.y) / 128 * S);
  const box = (x, y, r, c) => { for (let i = -r; i <= r; i++) for (let j = -r; j <= r; j++) set(px(x) + i, py(y) + j, c); };
  function each(b, len, fn) {
    for (let i = 0, p = 16; i < b.readUInt32LE(12); i++, p += len)
      fn(b.toString('latin1', p, p + 4), b.readFloatLE(p + 8), b.readFloatLE(p + 12));
  }
  each(doo, 74, (id, x, y) => {
    if (/^YT2/.test(id)) {
      const [w2, h2] = id === 'YT22' ? [20, 9] : [9, 20];
      for (let i = -w2; i <= w2; i++) for (let j = -h2; j <= h2; j++) set(px(x) + i, py(y) + j, [210,180,120]);
    } else if (id === 'LTlt' || id === 'ATtr') box(x, y, 4, [25,60,30]);
    else if (id === 'CTtr') box(x, y, 4, [55,45,60]);
    else if (id === 'LWw0') box(x, y, 9, [220,240,255]);
    else if (id === 'CObl' || id === 'NObt') box(x, y, 1, [150,150,170]);
    else if (/^LO/.test(id)) box(x, y, 4, [200,200,200]);
    else if (/^LTw/.test(id)) box(x, y, 5, [40,40,40]);
    else if (/^LTg/.test(id)) box(x, y, 8, [200,160,0]);
    else if (/^YSr/.test(id)) box(x, y, 5, [110,60,50]);
    else if (/^YS\d/.test(id)) box(x, y, 5, [60,80,180]);
    else if (/YOtf/.test(id)) box(x, y, 4, [255,130,0]);
    else if (/YScr|YOmb/.test(id)) box(x, y, 9, [90,90,100]);
    else if (/^NW|^YO[swo]s/.test(id)) box(x, y, 5, [240,240,240]);
    else if (/^(AP|ZP|AR)/.test(id)) box(x, y, 1, [130,190,90]);
    else if (/^(AO|AS|NO)/.test(id)) box(x, y, 4, [235,230,200]);
  });
  each(units, 115, (id, x, y) => { if (id !== 'sloc') box(x, y, 8, [160,30,160]); });
  const chunk = (t, d) => {
    const l = Buffer.alloc(4); l.writeUInt32BE(d.length);
    const body = Buffer.concat([Buffer.from(t), d]);
    const c = Buffer.alloc(4); c.writeUInt32BE(zlib.crc32(body));
    return Buffer.concat([l, body, c]);
  };
  const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(W, 0); ihdr.writeUInt32BE(W, 4); ihdr[8] = 8; ihdr[9] = 2;
  const rows = Buffer.alloc((W * 3 + 1) * W);
  for (let y = 0; y < W; y++) rgb.copy(rows, y * (W * 3 + 1) + 1, y * W * 3, (y + 1) * W * 3);
  return Buffer.concat([Buffer.from('89504e470d0a1a0a', 'hex'),
    chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(rows)), chunk('IEND', Buffer.alloc(0))]);
}
module.exports = { preview };
