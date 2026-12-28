const fs = require('fs');
const lib = require('wc3maptranslator');
for (const [file, name] of [['war3map.w3e', 'TerrainTranslator'],
    ['war3map.doo', 'DoodadsTranslator'], ['war3mapUnits.doo', 'UnitsTranslator'],
    ['war3map.w3i', 'InfoTranslator']]) {
  const orig = fs.readFileSync('map/files/' + file);
  try {
    const { json } = lib[name].warToJson(orig);
    const out = Buffer.from(lib[name].jsonToWar(json).buffer);
    console.log(file, 'read ok; rewrite', out.equals(orig) ? 'byte-identical'
      : `differs (${orig.length} -> ${out.length})`);
    if (file.endsWith('w3e')) console.log(' ', json.map, json.tileset, json.tilePalette.join(','));
  } catch (e) { console.log(file, 'FAILED:', e.message.slice(0, 160)); }
}
