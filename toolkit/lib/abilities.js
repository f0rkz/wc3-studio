// Writes custom abilities as war3map.w3a and war3mapSkin.w3a (object data version 3): gameplay
// values in the first, names, icons and tooltips in the second. Each ability is built on Channel
// (ANcl), which does nothing by itself; the map script supplies the effect when it is cast.
const INT = 0, UNREAL = 2, STRING = 3;
const TARGET = { none: 0, unit: 1, point: 2, both: 3 };

function mod(field, type, value, level, pointer) {
  const head = Buffer.alloc(16);
  head.write(field, 0, 'latin1');
  head.writeInt32LE(type, 4); head.writeInt32LE(level, 8); head.writeInt32LE(pointer, 12);
  let body;
  if (type === STRING) body = Buffer.from(value + '\0', 'utf8');
  else { body = Buffer.alloc(4); if (type === INT) body.writeInt32LE(value); else body.writeFloatLE(value); }
  return Buffer.concat([head, body, Buffer.alloc(4)]);
}

function table(objects) {
  const int = v => { const b = Buffer.alloc(4); b.writeInt32LE(v); return b; };
  const parts = [int(3), int(0), int(objects.length)];      // version, no changed originals, new ones
  for (const { id, mods } of objects) {
    parts.push(Buffer.from('ANcl' + id, 'latin1'), int(1), int(0), int(mods.length), ...mods);
  }
  return Buffer.concat(parts);
}

function abilityFiles(list) {
  const data = [], skin = [];
  for (const a of list) {
    const levels = a.mana.length;
    const game = [mod('alev', INT, levels, 0, 0), mod('aher', INT, 0, 0, 0)];
    const look = [mod('anam', STRING, a.name, 0, 0),
      mod('aart', STRING, 'ReplaceableTextures\\CommandButtons\\' + a.icon + '.blp', 0, 0),
      mod('abpx', INT, a.slot % 4, 0, 0), mod('abpy', INT, 1 + Math.floor(a.slot / 4), 0, 0), mod('ahky', STRING, a.hotkey, 0, 0)];
    for (let l = 1; l <= levels; l++) {
      game.push(mod('amcs', INT, a.mana[l - 1], l, 0), mod('acdn', UNREAL, a.cooldown[l - 1], l, 0),
        mod('aran', UNREAL, a.range, l, 0), mod('atar', STRING, a.targets, l, 0),
        mod('Ncl1', UNREAL, 0, l, 1), mod('Ncl2', INT, TARGET[a.target], l, 2),
        mod('Ncl3', INT, a.area ? 3 : 1, l, 3),                 // 1: a button; 2: a circle when aiming
        mod('Ncl4', UNREAL, 0, l, 4), mod('Ncl5', INT, 0, l, 5), mod('Ncl6', STRING, a.order, l, 6));
      if (a.area) game.push(mod('aare', UNREAL, a.area, l, 0));
      look.push(mod('atp1', STRING, `${a.name} (|cffffcc00${a.hotkey}|r) - rank ${l}`, l, 0),
        mod('aub1', STRING, a.tips[l - 1], l, 0));
    }
    data.push({ id: a.id, mods: game });
    skin.push({ id: a.id, mods: look });
  }
  return { 'war3map.w3a': table(data), 'war3mapSkin.w3a': table(skin) };
}
module.exports = { abilityFiles };
