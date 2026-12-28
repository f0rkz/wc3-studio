// Paints rock roads from the middle of the map to each of the four sides.
const fs = require('fs');
const { TerrainTranslator: T } = require('wc3maptranslator');
const { json } = T.warToJson(fs.readFileSync('map/files/war3map.w3e'));
const w = json.map.width + 1, h = json.map.height + 1;
const rock = json.tilePalette.indexOf('Lrok');
let changed = 0;
for (let y = 0; y < h; y++)
  for (let x = 0; x < w; x++) {
    const dx = Math.abs(x - (w - 1) / 2), dy = Math.abs(y - (h - 1) / 2);
    if ((dx <= 1 && dy <= 23) || (dy <= 1 && dx <= 23)) {
      json.groundTexture[y * w + x] = rock; changed++;
    }
  }
fs.writeFileSync('map/roads.w3e', Buffer.from(T.jsonToWar(json).buffer));
console.log('points painted', changed);
