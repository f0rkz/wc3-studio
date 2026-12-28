// Writes a synthetic 96x96 terrain, reads it back and compares.
// Checks the library against itself only, not against the World Editor.
const { TerrainTranslator } = require('wc3maptranslator');
const w = 96, h = 96, n = (w + 1) * (h + 1);
const fill = v => Array(n).fill(v);
const terrain = {
  tileset: 'L', customTileset: false,
  tilePalette: ['Ldrt', 'Lgrs'], cliffTilePalette: ['CLdi', 'CLgr'],
  map: { width: w, height: h, offset: { x: -6144, y: -6144 } },
  groundHeight: fill(8192), waterHeight: fill(8192), boundaryFlag: fill(false),
  flags: fill(0), groundTexture: fill(1), groundVariation: fill(0),
  cliffVariation: fill(0), cliffTexture: fill(0xf0), layerHeight: fill(2),
};
const { buffer } = TerrainTranslator.jsonToWar(terrain);
const back = TerrainTranslator.warToJson(buffer).json;
const differs = Object.keys(terrain)
  .filter(k => JSON.stringify(terrain[k]) !== JSON.stringify(back[k]));
console.log('bytes', buffer.length, 'differences:', differs.join(', ') || 'none');
