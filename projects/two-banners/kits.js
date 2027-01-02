// The eight heroes and their level 1 spells, in one place. Writes abilities.json and src/kits.lua.
//   node projects/two-banners/kits.js
const fs = require('fs'), path = require('path');

// purpose: [target, range, area, cooldown]; the script has one effect per purpose
const PURPOSE = {
  taunt: ['none', 0, 450, 15], strike: ['unit', 200, 0, 8], cheer: ['none', 0, 400, 14],
  mend: ['unit', 700, 0, 6], circle: ['point', 700, 300, 15], rebuke: ['unit', 600, 0, 10],
  bolt: ['unit', 700, 0, 4], storm: ['point', 800, 300, 12], companion: ['none', 0, 0, 30],
  mark: ['unit', 700, 0, 10], root: ['point', 600, 200, 14], step: ['point', 600, 0, 12],
};
const TEXT = {
  taunt: 'Enemies nearby must attack you for 4 seconds. Will resists.',
  strike: 'A melee strike that stuns for 3 seconds. Fortitude shakes it off.',
  cheer: 'Heals you and allies beside you for 4d10 + your modifier.',
  mend: 'Heals one ally, or yourself, for 4d10 + your modifier.',
  circle: 'Allies in the circle heal 1d10 a second for 8 seconds.',
  rebuke: 'Harms and stuns for 4 seconds. Will resists and shakes it off.',
  bolt: 'A bolt of magic. Rolls to hit against armor class.',
  storm: 'Harms every enemy in a circle, four times. Reflex halves it.',
  companion: 'Summons a companion that fights beside you for a minute.',
  mark: 'The target takes a third more harm for 10 seconds.',
  root: 'Roots enemies in a small circle for 6 seconds. Reflex resists.',
  step: 'Leap to a spot and vanish for 3 seconds.',
};

// faction, unit, name, resource, key modifier, armor class, dice [count, sides, plus], strong save, spells
const HEROES = [
  [1, 'Hmkg', 'Mountain King', 'rage', 17, [2, 10, 10], 'fort', [['A0F1', 'taunt', 'Challenge', 'Taunt', 20], ['A0F2', 'strike', 'Shield Slam', 'StormBolt', 20], ['A0F3', 'cheer', 'Hearth Ale', 'StrongDrink', 35]]],
  [1, 'Hpal', 'Paladin', 'mana', 16, [2, 8, 8], 'will', [['A0H1', 'mend', 'Mend', 'Heal', 50], ['A0H2', 'circle', 'Vigil', 'HealingSpray', 70], ['A0H3', 'rebuke', 'Rebuke', 'HolyBolt', 55]]],
  [1, 'Hamg', 'Archmage', 'mana', 12, [2, 6, 6], 'will', [['A0C1', 'bolt', 'Frostbolt', 'FrostBolt', 35], ['A0C2', 'storm', 'Blizzard', 'Blizzard', 75], ['A0C3', 'companion', 'Water Elemental', 'SummonWaterElemental', 80]]],
  [1, 'Hvwd', 'Ranger', 'stamina', 14, [2, 8, 8], 'ref', [['A0S1', 'mark', 'Marked Prey', 'SearingArrowsOn', 20], ['A0S2', 'root', 'Snare', 'Ensnare', 20], ['A0S3', 'step', 'Shadow Step', 'WindWalkOn', 35]]],
  [2, 'Otch', 'Tauren Chieftain', 'rage', 17, [2, 10, 10], 'fort', [['A0F4', 'taunt', 'Bellow', 'BattleRoar', 20], ['A0F5', 'strike', 'Totem Smash', 'Pulverize', 20], ['A0F6', 'cheer', 'Tribal Drum', 'Drum', 35]]],
  [2, 'Oshd', 'Shadow Hunter', 'mana', 16, [2, 8, 8], 'will', [['A0H4', 'mend', 'Healing Wave', 'HealingWave', 50], ['A0H5', 'circle', 'Healing Ward', 'HealingWard', 70], ['A0H6', 'rebuke', 'Jinx', 'Hex', 55]]],
  [2, 'Ogld', 'Warlock', 'mana', 12, [2, 6, 6], 'will', [['A0C4', 'bolt', 'Shadow Bolt', 'DeathCoil', 35], ['A0C5', 'storm', 'Rain of Fire', 'Fire', 75], ['A0C6', 'companion', 'Voidwalker', 'DarkSummoning', 80]]],
  [2, 'Obla', 'Blademaster', 'stamina', 15, [2, 8, 9], 'ref', [['A0S4', 'mark', 'Blood Brand', 'Bloodlust', 20], ['A0S5', 'root', 'Bolas', 'Ensnare', 20], ['A0S6', 'step', 'Wind Walk', 'WindWalkOn', 35]]],
];
const ORDERS = ['holybolt', 'flamestrike', 'thunderbolt'];      // the spells of one hero must differ

const abilities = [];
for (const [, , , , , , , spells] of HEROES) spells.forEach(([id, purpose, name, icon, cost], slot) => {
  const [target, range, area, cooldown] = PURPOSE[purpose];
  abilities.push({ id, name, icon: 'BTN' + icon, hotkey: 'QWE'[slot], slot, order: ORDERS[slot], target,
    targets: purpose === 'mend' || purpose === 'circle' ? 'friend,self,ground,air,organic,vuln,invu' : 'enemy,neutral,ground,air,organic,vuln',
    range, ...(area && target === 'point' ? { area } : {}), mana: [cost], cooldown: [cooldown], tips: [TEXT[purpose]] });
});
fs.writeFileSync(path.join(__dirname, 'abilities.json'), JSON.stringify(abilities, null, 2) + '\n');

const lua = ['-- Written by kits.js; do not edit.', 'KITS = {'];
for (const [side, unit, name, resource, ac, [count, sides, plus], strong, spells] of HEROES) {
  lua.push(`    { side = ${side}, unit = "${unit}", name = "${name}", resource = "${resource}", ac = ${ac}, count = ${count}, sides = ${sides}, plus = ${plus}, strong = "${strong}",`,
    '      spells = { ' + spells.map(([id, purpose, n]) => `{ id = "${id}", purpose = "${purpose}", name = "${n}" }`).join(', ') + ' } },');
}
lua.push('}', '');
fs.writeFileSync(path.join(__dirname, 'src/kits.lua'), lua.join('\n'));
console.log('wrote abilities.json and src/kits.lua');
