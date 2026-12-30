// Writes changes to standard units as war3map.w3u (object data version 3, no levels on unit fields).
// So far only one change: taking away a hero's standard abilities, and with them the skill button.
function unitFiles({ noHeroAbilities = [] }) {
  const int = v => { const b = Buffer.alloc(4); b.writeInt32LE(v); return b; };
  const parts = [int(3), int(noHeroAbilities.length)];
  for (const id of noHeroAbilities) {
    // original id, no new id, one set of changes (flag 0), one change: uhab = empty text
    parts.push(Buffer.from(id, 'latin1'), int(0), int(1), int(0), int(1),
      Buffer.from('uhab', 'latin1'), int(3), Buffer.from('\0'), int(0));
  }
  parts.push(int(0));       // no new units
  return { 'war3map.w3u': Buffer.concat(parts) };
}
module.exports = { unitFiles };
