// Set dressing, composed by hand: matched pairs, straight rows and grids on the 64 grid, everything
// facing the camera. toolkit/terrain.js places what this returns. No random positions or turns here.
module.exports = layout => {
  const items = [];
  const snap = v => Math.round(v / 64) * 64;
  const put = (id, x, y, scale = 1) => items.push({ id, x: snap(x), y: snap(y), scale });
  // n things evenly from one point to another
  const row = (id, [ax, ay], [bx, by], n, scale) => {
    for (let i = 0; i < n; i++) put(id, ax + (bx - ax) * (n === 1 ? 0 : i / (n - 1)), ay + (by - ay) * (n === 1 ? 0 : i / (n - 1)), scale);
  };
  // two of a thing, either side of a north-south line
  const pair = (id, x, y, apart, scale) => { put(id, x - apart / 2, y, scale); put(id, x + apart / 2, y, scale); };
  // stone wall: straight runs of one-cell pieces
  const wall = (a, b) => {
    const flat = a[1] === b[1], n = Math.round(Math.abs(flat ? b[0] - a[0] : b[1] - a[1]) / 128) + 1;
    row(flat ? 'LTw0' : 'LTw2', a, b, n);
  };
  // a fenced graveyard: rows of graves, open on the south side
  const graveyard = (cx, cy, columns, rows) => {
    const w = snap(columns * 192 / 2 + 64), h = snap(rows * 224 / 2 + 64);
    for (let r = 0; r < rows; r++) for (let c = 0; c < columns; c++)
      put('LOpg', cx + (c - (columns - 1) / 2) * 192, cy + (r - (rows - 1) / 2) * 224);
    wall([cx - w, cy + h], [cx + w, cy + h]);
    wall([cx - w, cy - h], [cx - w, cy + h - 128]);
    wall([cx + w, cy - h], [cx + w, cy + h - 128]);
  };
  const toLine = (x, y, [ax, ay], [bx, by]) => {
    const t = Math.max(0, Math.min(1, ((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / (((bx - ax) ** 2 + (by - ay) ** 2) || 1)));
    return Math.hypot(x - ax - t * (bx - ax), y - ay - t * (by - ay));
  };
  const lines = layout.paths.flatMap(p => p.points.slice(1).map((b, i) => ({ a: p.points[i], b, half: p.width / 2, road: !/^lane/.test(p.name) })));
  // the buildings the map script stands in each town
  const at = (name, dx, dy) => [layout.routes.places[name][0] + dx, layout.routes.places[name][1] + dy];
  const doors = [[-704, 320], [-704, -64], [-896, -384], [64, -768], [768, -512], [576, 448], [192, 640], [640, 128]].map(([x, y]) => at('camp', x, y))
    .concat([at('cairncross', -512, 256), at('cairncross', 448, -256), at('cairncross', 448, -640), at('cairncross', 0, -640),
      at('greyfold', -512, 256), at('greyfold', 448, 320), at('greyfold', 0, -512), at('greyfold', -448, -320),
      at('landing', -448, 320), at('landing', 448, 320), at('landing', 192, -512)]);
  const stands = (x, y) =>
    Math.min(...layout.clearings.map(c => Math.hypot(x - c.at[0], y - c.at[1]) - c.radius), ...lines.map(l => toLine(x, y, l.a, l.b) - l.half)) < 0
    && lines.every(l => !l.road || toLine(x, y, l.a, l.b) > 200)
    && doors.every(([a, b]) => Math.hypot(x - a, y - b) > 240)
    && items.every(s => Math.hypot(x - s.x, y - s.y) > 160);

  // pairs of things flanking a road, at a steady spacing, facing each other squarely
  const avenue = (id, name, every, side, from = every, to = Infinity, scale) => {
    const p = layout.paths.find(q => q.name === name);
    let walked = 0, next = from;
    for (let i = 1; i < p.points.length; i++) {
      const [ax, ay] = p.points[i - 1], [bx, by] = p.points[i], len = Math.hypot(bx - ax, by - ay);
      while (next <= walked + len && next <= to) {
        const t = (next - walked) / len, x = ax + (bx - ax) * t, y = ay + (by - ay) * t;
        const nx = -(by - ay) / len * side, ny = (bx - ax) / len * side;
        if (stands(x + nx, y + ny) && stands(x - nx, y - ny)) { put(id, x + nx, y + ny, scale); put(id, x - nx, y - ny, scale); }
        next += every;
      }
      walked += len;
    }
  };
  // goods stacked in a tidy row
  const stack = (x, y, ...ids) => ids.forEach((id, i) => put(id, x + i * 128, y));

  // ---- Emberfast yard: a lit avenue from the gate, stores by the barracks and armoury
  for (const y of [-13120, -12608, -12096]) pair('LOlp', 1024, y, 704);
  stack(1856, -12160, 'LTbr', 'LTbr', 'LTcr');
  stack(1856, -13888, 'LTcr', 'LTcr', 'LTbr');
  pair('AOks', -704, -14144, 512);

  // ---- the waystone shrines: stone columns round each statue, open to the south
  // every place named shrine_ gets one; its stone in src/travel.lua stands on the same spot
  const stones = Object.entries(layout.routes.places).filter(([n]) => n.startsWith('shrine_')).map(([, at]) => at);
  for (const [x, y] of stones)
    for (const [dx, dy] of [[-192, -64], [192, -64], [-192, 128], [192, 128], [-128, 256], [128, 256]]) {
      put('YSco', x + dx, y + dy);
      items[items.length - 1].solid = true;
    }

  // ---- Emberwatch
  put('LOsp', 192, -4352); put('LSwl', 320, -4224);
  put('LOtr', -512, -4416); put('LOhp', -512, -4544);                // the inn's trough and rail
  stack(-1152, -4672, 'LTbr', 'LTbr', 'LTcr');                        // behind the tavern
  put('LOch', 512, -3840); stack(704, -3904, 'LTcr', 'LTbs');        // by the smithy
  graveyard(-1664, -1408, 3, 2);                                     // the keepers' graves

  // ---- the barrow, underground: a ring of stone columns to fight around, open in the middle and behind them,
  // and graves along the far wall
  for (let i = 0; i < 8; i++) {
    const a = (i + 0.5) * Math.PI / 4;
    put('YSco', Math.round(1024 + 640 * Math.cos(a)), Math.round(-27264 + 640 * Math.sin(a)));
  }
  row('LOgr', [640, -26364], [1408, -26364], 4);

  // ---- Wickmere: the well over the cistern, carts and stores, and the fever's new graves
  put('LSwl', 9000, -13200); put('LOsp', 8640, -12992);
  stack(9600, -13568, 'LTbr', 'LTbr', 'LTcr'); stack(8000, -12544, 'LTcr', 'LTbr');
  graveyard(10240, -12288, 2, 2);
  for (const y of [-12160, -11776]) pair('LOlp', 9024, y, 704);

  // ---- Ferry Landing
  row('LTbr', [-8384, -4416], [-8128, -4416], 3);
  row('LTcr', [-8512, -4928], [-8256, -4928], 3);
  put('LOlp', -8448, -4480); put('LOsp', -7552, -4544);
  put('NWrw', -8192, -5184); put('NWrw', -7936, -5184);

  // ---- the drowned village: a street of wrecks
  row('NWrd', [-11776, -4288], [-10624, -4288], 3);
  row('LOcb', [-11648, -5120], [-10752, -5120], 2);

  // ---- the chapel: an aisle up to the lamp
  for (const y of [-2304, -1920, -1536]) pair('ASbc', -12800, y, 512);
  pair('AOks', -12800, -832, 640);

  // ---- Emberfast
  for (const x of [640, 1408]) put('LRsb', x, -14272);
  row('LOwp', [2048, -13824], [2432, -13824], 3);                    // arms by the armoury
  row('LOwp', [2048, -13952], [2432, -13952], 3);
  row('LTcr', [-512, -11648], [0, -11648], 5);                       // stores along the north wall
  row('LTbr', [1920, -11648], [2432, -11648], 5);
  pair('LOhb', -640, -13952, 192); pair('LRsb', 1024, -11648, 768);

  // ---- Cairn Cross and the Downs
  stack(9088, -3712, 'LTbx', 'LTbx', 'LTcr'); put('LSwl', 9728, -2304); put('LOsp', 9280, -2944);
  for (const y of [1152, 1408]) { row('LOpg', [14656, y], [15040, y], 3); row('LOpg', [15936, y], [16320, y], 3); }
  for (const [x, y] of [[15232, 3456], [18368, 1472], [16384, -1984]]) { pair('ASbc', x, y + 256, 512); }

  // ---- Greyfold and the Tower court
  put('LSwl', 1152, 11008); put('LOsp', 704, 10944); stack(512, 10752, 'LTbr', 'LTcr');
  pair('AOks', 512, 13952, 640); pair('ASbc', 512, 13504, 640);
  for (const y of [18560, 18944, 19328, 19712]) pair('ASbc', 512, y, 1280);

  // ---- the hunter's camp and Witherwood
  put('NOft', -16192, 5696); put('LOcb', -16448, 5696); stack(-16128, 5760, 'LTcr', 'LTbr');
  for (const [x, y] of [[-14848, 7360], [-14144, 7360]]) put('AOhs', x, y);

  // ---- roads: lamp posts near every settlement, where the keepers once lit the way
  avenue('LOlp', 'trail', 768, 256, 640, 2200);
  avenue('LOlp', 'westroad', 768, 256, 640, 2200);
  avenue('LOlp', 'southroad', 768, 256, 640, 2200);
  avenue('LOlp', 'eastroad', 768, 256, 640, 2200);
  avenue('LOlp', 'causeway', 768, 256, 640, 3200);
  avenue('LOlp', 'northroad', 1024, 256, 8200);
  avenue('ASbc', 'towerroad', 640, 256, 1800, 3400);
  avenue('AOks', 'towerroad', 1280, 256, 4400, 6200);
  avenue('LOlp', 'millroad', 1024, 256, 1024, 3200);

  // ---- dungeons: furniture against the north wall of every room, braced corners, a colonnade to the throne
  const DRESS = {
    crypt: { wall: ['LOgr', 'LOgr'], corner: 'LOsk', post: 'LOss' },
    vault: { wall: ['ASbc', 'ASbr'], corner: 'ASbc', post: 'ASbc' },
    roots: { wall: ['AOhs', 'APms'], corner: 'GPsh', post: 'AOhs' },
    under: { wall: ['LTcr', 'LTbr'], corner: 'DRst', post: 'DRst' },
    archive: { wall: ['DObk', 'DObk'], corner: 'AOks', post: 'YSco' },
  };
  for (const [key, dress] of Object.entries(DRESS)) {
    for (const c of layout.clearings.filter(q => q.name && q.name.startsWith(key))) {
      const room = c.name.slice(key.length), [x, y] = c.at, r = c.radius;
      if (!/^(In|Hall|A|B|Cache|Throne|LeverA|LeverB)$/.test(room)) continue;
      // halls and the throne have a passage in the middle of the north wall, so the rows stand either side
      const north = y + snap(r * 0.72);
      for (const side of [-1, 1]) {
        const from = x + side * 384, to = x + side * snap(r * 0.62);
        if (r >= 800) row(dress.wall[0], [from, north], [to, north], 3);
        else put(dress.wall[side < 0 ? 0 : 1], x + side * 256, north);
        put(dress.corner, x + side * snap(r * 0.7), y - snap(r * 0.55), key === 'archive' ? 0.6 : 1);
      }
      if (room === 'Throne') for (const dy of [-512, -192, 128]) pair(dress.post, x, y + dy, 704);
      if (room === 'Hall') pair(dress.post, x, y - 320, 1024);
    }
  }
  return items;
};
