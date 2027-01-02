// The eight heroes and their spells, in one place. Writes abilities.json and src/kits.lua.
//   node projects/two-banners/kits.js
const fs = require('fs'), path = require('path');

// purpose: [target, range, area, cooldown]; the script has one effect per purpose
const PURPOSE = {
  taunt: ['none', 0, 450, 15], strike: ['unit', 200, 0, 8], cheer: ['none', 0, 400, 14],
  mend: ['unit', 700, 0, 6], circle: ['point', 700, 300, 15], rebuke: ['unit', 600, 0, 10],
  bolt: ['unit', 700, 0, 4], storm: ['point', 800, 300, 12], companion: ['none', 0, 0, 30],
  mark: ['unit', 700, 0, 10], root: ['point', 600, 200, 14], step: ['point', 600, 0, 12],
  // level 4
  polymorph: ['unit', 600, 0, 20], fear: ['unit', 600, 0, 20], blink: ['point', 600, 0, 15], gate: ['none', 0, 0, 20],
  shove: ['unit', 200, 0, 12], guard: ['unit', 600, 0, 30], greatheal: ['unit', 700, 0, 20], bless: ['none', 0, 450, 40],
  aimed: ['unit', 800, 0, 12], mortal: ['unit', 200, 0, 12], volley: ['point', 800, 250, 14], cleave: ['none', 0, 250, 14],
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
  polymorph: 'Turns an enemy into a sheep for 8 seconds. Any harm breaks it. Will resists.',
  fear: 'An enemy flees for 6 seconds, unable to act. Will resists.',
  blink: 'Jump a short way.',
  gate: 'Cast to set a mark. Cast again within a minute to return to it.',
  shove: 'Knocks an enemy back. Fortitude resists.',
  guard: 'Take the blows meant for an ally for 10 seconds, while you stay near.',
  greatheal: 'Heals one ally, or yourself, for 8d10 + your modifier.',
  bless: 'You and allies beside you add 1d4 to attack rolls for 20 seconds.',
  aimed: 'One heavy shot, rolled with advantage.',
  mortal: 'One heavy blow, rolled with advantage.',
  volley: 'Attack every enemy in a circle.',
  cleave: 'Attack every enemy around you.',
};

// faction, unit, name, resource, key modifier, armor class, dice [count, sides, plus], strong save, spells
const HEROES = [
  [1, 'Hmkg', 'Warrior', 'rage', 17, [2, 10, 10], 'fort', [['A0F1', 'taunt', 'Challenge', 'Taunt', 20], ['A0F2', 'strike', 'Shield Slam', 'StormBolt', 20], ['A0F3', 'cheer', 'Hearth Ale', 'StrongDrink', 35], ['A1F1', 'shove', 'Shove', 'Bash', 35], ['A1F2', 'guard', 'Guard', 'Defend', 35]]],
  [1, 'Hpal', 'Paladin', 'mana', 16, [2, 8, 8], 'will', [['A0H1', 'mend', 'Mend', 'Heal', 50], ['A0H2', 'circle', 'Vigil', 'HealingSpray', 70], ['A0H3', 'rebuke', 'Rebuke', 'HolyBolt', 55], ['A1H1', 'greatheal', 'Greater Mend', 'Resurrection', 110], ['A1H2', 'bless', 'Blessing', 'InnerFire', 60]]],
  [1, 'Hjai', 'Mage', 'mana', 12, [2, 6, 6], 'will', [['A0C1', 'bolt', 'Frostbolt', 'FrostBolt', 35], ['A0C2', 'storm', 'Blizzard', 'Blizzard', 75], ['A0C3', 'companion', 'Water Elemental', 'SummonWaterElemental', 80], ['A1C1', 'polymorph', 'Polymorph', 'Polymorph', 70], ['A1C2', 'blink', 'Blink', 'Blink', 60]]],
  [1, 'Hvwd', 'Ranger', 'stamina', 14, [2, 8, 8], 'ref', [['A0S1', 'mark', 'Marked Prey', 'SearingArrowsOn', 20], ['A0S2', 'root', 'Snare', 'Ensnare', 20], ['A0S3', 'step', 'Shadow Step', 'WindWalkOn', 35], ['A1S1', 'aimed', 'Aimed Shot', 'Marksmanship', 35], ['A1S2', 'volley', 'Volley', 'ImpalingBolt', 35]]],
  [2, 'Otch', 'Warrior', 'rage', 17, [2, 10, 10], 'fort', [['A0F4', 'taunt', 'Bellow', 'BattleRoar', 20], ['A0F5', 'strike', 'Totem Smash', 'Pulverize', 20], ['A0F6', 'cheer', 'Tribal Drum', 'Drum', 35], ['A1F3', 'shove', 'Gore', 'Impale', 35], ['A1F4', 'guard', 'Blood Bond', 'SpiritLink', 35]]],
  [2, 'Oshd', 'Shadow Hunter', 'mana', 16, [2, 8, 8], 'will', [['A0H4', 'mend', 'Healing Wave', 'HealingWave', 50], ['A0H5', 'circle', 'Healing Ward', 'HealingWard', 70], ['A0H6', 'rebuke', 'Jinx', 'Hex', 55], ['A1H3', 'greatheal', 'Spirit Surge', 'Rejuvenation', 110], ['A1H4', 'bless', "Loa's Favor", 'BigBadVoodooSpell', 60]]],
  [2, 'Ogld', 'Warlock', 'mana', 12, [2, 6, 6], 'will', [['A0C4', 'bolt', 'Shadow Bolt', 'DeathCoil', 35], ['A0C5', 'storm', 'Rain of Fire', 'Fire', 75], ['A0C6', 'companion', 'Voidwalker', 'DarkSummoning', 80], ['A1C3', 'fear', 'Fear', 'HowlOfTerror', 70], ['A1C4', 'gate', 'Demon Gate', 'DarkPortal', 60]]],
  [2, 'Obla', 'Blademaster', 'stamina', 15, [2, 8, 9], 'ref', [['A0S4', 'mark', 'Blood Brand', 'Bloodlust', 20], ['A0S5', 'root', 'Bolas', 'Ensnare', 20], ['A0S6', 'step', 'Wind Walk', 'WindWalkOn', 35], ['A1S3', 'mortal', 'Mortal Strike', 'CriticalStrike', 35], ['A1S4', 'cleave', 'Cleave', 'CleavingAttack', 35]]],
];
// The game refuses a point order once a spell of another target type has used the same order name, so
// each target type has its own five, one for each button.
const ORDERS = {
  unit: ['holybolt', 'thunderbolt', 'shockwave', 'silence', 'dispel'],
  point: ['flamestrike', 'blizzard', 'carrionswarm', 'rainofchaos', 'breathoffire'],
  none: ['thunderclap', 'cloudoffog', 'healingspray', 'stampede', 'earthquake'],
};

const abilities = [];
for (const [, , , , , , , spells] of HEROES) spells.forEach(([id, purpose, name, icon, cost], slot) => {
  const [target, range, area, cooldown] = PURPOSE[purpose];
  abilities.push({ id, name, icon: 'BTN' + icon, hotkey: 'QWERF'[slot], slot, order: ORDERS[target][slot], target,
    targets: ['mend', 'circle', 'greatheal'].includes(purpose) ? 'friend,self,ground,air,organic,vuln,invu'
      : purpose === 'guard' ? 'friend,ground,air,organic,vuln,invu,notself' : 'enemy,neutral,ground,air,organic,vuln',
    range, ...(area && target === 'point' ? { area } : {}), mana: [cost], cooldown: [cooldown], tips: [TEXT[purpose]] });
});
fs.writeFileSync(path.join(__dirname, 'abilities.json'), JSON.stringify(abilities, null, 2) + '\n');

// Movement speed where a hero's own model is not what we want: Jaina walks, and keeps the pace of the
// mounted Archmage she replaced.
const SPEED = { Hjai: 320 };
const lua = ['-- Written by kits.js; do not edit.', 'KITS = {'];
for (const [side, unit, name, resource, ac, [count, sides, plus], strong, spells] of HEROES) {
  lua.push(`    { side = ${side}, unit = "${unit}", name = "${name}", resource = "${resource}", ac = ${ac}, count = ${count}, sides = ${sides}, plus = ${plus}, strong = "${strong}",${SPEED[unit] ? ` speed = ${SPEED[unit]},` : ''}`,
    '      spells = { ' + spells.map(([id, purpose, n], slot) => `{ id = "${id}", purpose = "${purpose}", name = "${n}", order = "${ORDERS[PURPOSE[purpose][0]][slot]}", level = ${slot < 3 ? 1 : 4} }`).join(', ') + ' } },');
}
lua.push('}', '');
fs.writeFileSync(path.join(__dirname, 'src/kits.lua'), lua.join('\n'));
console.log('wrote abilities.json and src/kits.lua');
