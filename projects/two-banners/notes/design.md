# Two Banners (working title)

Horde against Alliance, four players a side. Visual design comes first; mechanics are layered in later.

## Agreed (user, 2027-01-01)
- The layout: Alliance in the west, Horde in the east, mirrored, meeting in a central battleground.
- Each side: one large fortified capital and at least eight towns. Extremely large map.
- Alliance land: stone mountains and alpine features, not walls of trees. Horde land: harsh canyons.
- Every town has its own questing area.
- Some quests mean sneaking behind enemy lines, possibly by tunnels built on the dungeon system.
- Dungeons as in The Last Lantern, plus a harder PvP dungeon.

## Look (agreed)
Alliance: green alpine (grass, pines, stone mountains, snow only on high peaks).
Test map: `node projects/two-banners/cliff-test.js` (snow, grassy and Barrens cliffs in one map works).

## Tunnels (agreed: one way in, and hard to get through)
Proposed gauntlet, not yet agreed:
1. Earn it: a quest chain ending in the top band (15-20) gives the tunnel key.
2. Four together: puzzle gates that need all four players, as in the Lantern dungeons.
3. A tunnel that fights back: patrols, traps, cave-ins.
4. A warden boss before the exit.
5. The enemy hears it (agreed): digging horns warn the other side when the warden is engaged, so
   they can wait at the exit.
   Proposed: two or three possible exits, so defenders have to guess.
6. A wipe sends the party home and the tunnel resets.

## Proposed, not yet agreed
- Map: 480x480, the supported maximum. Eight player slots, two teams.
- Three passes: north keep, the Pit (PvP dungeon under the middle), south keep.
- Horde mood: red mesas, gorges, bone fields, lava cracks near Gorehold.
- One tunnel per side: Alliance in the north, Horde in the south, each coming up behind the enemy capital.

## Towns and questing areas
Level bands follow distance from the capital.

| Band  | Alliance town: area                | Horde town: area                    |
|-------|------------------------------------|-------------------------------------|
| 1-5   | Eagle's Rest: gryphon crags        | Sunscar: harpy spires               |
| 1-5   | Millbrook: flooded mill fields     | Drumrock: kodo flats                |
| 5-10  | Stonewatch: bandit quarry          | Redfang: wolf gorge                 |
| 5-10  | Ambergate: haunted orchard         | Dustmoot: bone field                |
| 10-15 | Frosthollow: frozen lake           | Ashmaw: lava fissures               |
| 10-15 | Pinecrest: timber wolf woods       | Thornpit: quilboar thorns           |
| 15-20 | Kingsford: troll ford              | Bloodwell: centaur camps            |
| 15-20 | Southmere: marsh                   | Boar's Hollow: scorpion sinkholes   |

Capitals: Highcrown (Alliance), Gorehold (Horde).

## Open

## Technical, to prove first
- A blank 480x480 base map has to be saved from the World Editor; the build cannot make one.
- Small test: snowy rock cliffs and red rock cliffs in one map (a map allows two cliff types).
- Tunnel and dungeon interiors need their own space inside the map bounds.

## Rough map (2027-01-01)
`node projects/two-banners/terrain.js` builds the 480x480 terrain, trees and minimap into `map/` (see
`slice.md` for the full build). Both landscapes seen in game.
Camera: locked to the hero (agreed); L or `-camera` frees it.

## Road encampments (agreed, 2027-01-01)
Mob camps spawn along the roads. Usually a small force, sometimes a larger one or a mini boss.

Agreed: each camp rerolls its strength every time it returns.

Proposed, not yet agreed:
- 13 camp sites a side, mirrored.

| Road band         | Small | Large | Mini boss |
|-------------------|-------|-------|-----------|
| Near the capital  | 80    | 18    | 2         |
| Between towns     | 65    | 28    | 7         |
| Approaching front | 45    | 37    | 18        |

(Chances out of 100.)
- A camp returns a few minutes after it is cleared, never while a player can see the spot.
- Camp levels follow the road's level band.
- Alliance roads: bandits, gnolls, trolls, ogres. Horde roads: centaurs, quilboar, harpies, kobolds.
- A mini boss is announced by sound or a banner, so a party can go round it.

## The front (agreed, 2027-01-01)
The teams cannot reach each other from the start. Crossing is a higher level activity (10+), and
regions scale by level.
Proposed: each of the three passes turns back anyone under level 10, from both sides.

## Still to think about (user wants to ponder these; nothing agreed)
Getting home from behind enemy lines:
- A recall with a long cast that damage interrupts.
- A hidden way home to find in enemy land (smuggler, old well, second tunnel).
- Fight back through a front pass.

Factions share the same four roles (agreed). Heroes proposed, each side with its own spells:

| Role          | Alliance      | Horde            |
|---------------|---------------|------------------|
| Front line    | Warrior       | Warrior          |
| Healer        | Paladin       | Shadow Hunter    |
| Caster        | Mage          | Warlock          |
| Scout, damage | Ranger        | Blademaster      |

Warlock (agreed as Horde caster): shadow and fire that burns over time, fear and curses, a summoned
demon. Mirrors the Mage: frost and arcane bursts, slows and freezes, a water elemental. There is
no stock Warlock hero, so one is built from an orc spellcaster model with its own spells.

The models a class can use are listed in [heroes.md](heroes.md).

## Spells
Agreed: every hero has 8 spells.

Proposed, not yet agreed. Mirrored pairs share a purpose, unlock level and power budget.

| Level | Purpose        | Mage                                   | Warlock                                         |
|-------|----------------|--------------------------------------------|-------------------------------------------------|
| 1     | Bolt           | Frostbolt: hurts and slows                 | Shadow Bolt: hurts, then keeps burning          |
| 1     | Area damage    | Blizzard: ice falls on a spot              | Rain of Fire: fire falls on a spot              |
| 1     | Companion      | Water Elemental: ranged, slows             | Voidwalker: tough, holds enemies                |
| 4     | Disable one    | Polymorph: harmless until hurt             | Fear: flees, unable to act                      |
| 4     | Escape         | Blink: jump a short way                    | Demon Gate: set a mark, then return to it       |
| 6     | Protect self   | Ice Barrier: absorbs damage                | Soul Link: the companion takes part of the harm |
| 8     | Root a group   | Frost Nova: freezes those beside you       | Grasping Shadows: holds those in an area        |
| 12    | Ultimate       | Glacial Storm: large, long, freezes        | Infernal: falls, stuns, then fights for you     |

## Dice (agreed: spells roll on the d20 system from The Last Lantern)
Lantern rolls weapon attacks and saves, but not spell damage. Here spells roll too.

Proposed rules, not yet agreed:
- Aimed spells: d20 + spell attack against armor class. A 20 doubles the damage dice, a 1 misses.
- Other harmful spells: the target saves, d20 + bonus against 8 + proficiency + casting modifier.
- Damage is dice plus modifier. A saved area spell does half; a saved disable does nothing.
- Players save like creatures do, so the same rules hold in PvP.
- Agreed: a disabled player gets repeat saves, spaced evenly across the effect duration.
  Agreed: three repeats, at a quarter, half and three quarters (4 s effect: every 1 s;
  12 s effect: every 3 s).
- Strong saves by role: front line fortitude, healer and caster will, scout reflex.

| Purpose        | Caster spells                       | Roll                           |
|----------------|-------------------------------------|--------------------------------|
| Bolt           | Frostbolt / Shadow Bolt             | Spell attack; burn ends on fortitude |
| Area damage    | Blizzard / Rain of Fire             | Reflex for half                |
| Companion      | Water Elemental / Voidwalker        | Attacks roll with caster bonus |
| Disable one    | Polymorph / Fear                    | Will to resist                 |
| Escape         | Blink / Demon Gate                  | None                           |
| Protect self   | Ice Barrier / Soul Link             | Barrier strength is rolled; link none |
| Root a group   | Frost Nova / Grasping Shadows       | Reflex to resist               |
| Ultimate       | Glacial Storm / Infernal            | Reflex for half, fortitude against freeze or stun |

## Spell pairs for the other roles (draft, not yet agreed)
Unlock levels match the casters. Alliance kits reuse The Last Lantern where they can.

### Front line: Warrior (both sides)
| Lvl | Purpose               | Alliance      | Horde            | Roll                         |
|-----|-----------------------|---------------|------------------|------------------------------|
| 1   | Force attacks on you  | Challenge     | Bellow           | Will to resist               |
| 1   | Strike and stun       | Shield Slam   | Totem Smash      | Attack; fortitude vs stun    |
| 1   | Heal those beside you | Hearth Ale    | Tribal Drum      | Dice heal                    |
| 4   | Knock back            | Shove         | Gore             | Fortitude to resist          |
| 4   | Take an ally's blows  | Guard         | Blood Bond       | None                         |
| 6   | Allies get advantage  | War Cry       | War Chant        | None                         |
| 8   | Allies take less harm | Unbroken      | Ancestral Hide   | None                         |
| 12  | Cannot be felled      | Last Stand    | Reincarnation    | None                         |

### Healer: Paladin / Shadow Hunter
| Lvl | Purpose              | Paladin           | Shadow Hunter  | Roll                   |
|-----|----------------------|-------------------|----------------|------------------------|
| 1   | Heal one             | Mend              | Healing Wave   | Dice heal              |
| 1   | Healing circle       | Vigil             | Healing Ward   | Dice heal each pulse   |
| 1   | Harm and stun        | Rebuke            | Jinx           | Will to resist         |
| 4   | Great heal           | Greater Mend      | Spirit Surge   | Dice heal              |
| 4   | Bonus to attacks     | Blessing          | Loa's Favor    | +1d4                   |
| 6   | Drive enemies away   | Turn Back         | Evil Eye       | Will to resist         |
| 8   | Circle they can't enter | Dawnward       | Serpent Circle | Will to push through   |
| 12  | Great heal, raise the fallen | Daybreak  | Big Voodoo     | Dice heal              |

### Damage: Ranger / Blademaster
| Lvl | Purpose           | Ranger        | Blademaster   | Roll                         |
|-----|-------------------|---------------|---------------|------------------------------|
| 1   | Mark a target     | Marked Prey   | Blood Brand   | None                         |
| 1   | Root              | Snare         | Bolas         | Reflex to resist             |
| 1   | Move and hide     | Shadow Step   | Wind Walk     | None                         |
| 4   | One heavy blow    | Aimed Shot    | Mortal Strike | Attack with advantage        |
| 4   | Hit several       | Volley        | Cleave        | Attack each                  |
| 6   | Scout ahead       | Raven         | Spirit Wolf   | None                         |
| 8   | Damage all around | Arrow Storm   | Bladestorm    | Reflex for half              |
| 12  | Marked foes crit  | Moonlit Hunt  | Blood Moon    | None                         |

## Stamina (agreed: Ranger and Blademaster use stamina, not mana; it recharges faster over time)
Read as: the longer a scout goes without spending, the faster it refills. Numbers are proposals.
- Pool of 100 for every scout.
- Refill: 5 a second right after spending, 10 after 3 s without spending, 20 after 6 s.
- Costs: light (mark, root) 20, medium (escape, heavy blow, area) 35, big (level 8) 55,
  ultimate 80.
- Technical: drive the game's mana bar by script. It stays blue unless we draw our own bar.

## Rage (agreed: both factions' Warriors build rage over time instead of using a pool)
Agreed: it builds from time in combat and from hits given and taken. Numbers are proposals.
- Starts at 0, caps at 100.
- In combat: +3 a second, +5 for each hit landed, +8 for each hit taken.
- Out of combat (6 s without a blow): drains 5 a second.
- Costs: light (force attacks, strike) 20, medium (heal, knock back, guard) 35, big 55,
  ultimate 100.
- Level 1 spells need no long wait: a fight's first seconds pay for a strike.

## City capture (agreed concept: cities can be captured, so the war can push toward a capital)
Proposed rules, not yet agreed:
- Capture in order only. Three roads of advance lead to each capital:
  north Kingsford, then Frosthollow; middle Stonewatch or Ambergate, then Eagle's Rest or
  Millbrook; south Southmere, then Pinecrest. The Horde side mirrors this.
- Take a town by beating its captain and holding the square while a banner rises. Defenders in
  the square stop the count.
- An occupied town serves the invaders (inn, travel). Its owners keep their quests at a refugee
  camp outside, so no one is locked out of levelling.
- Holding both towns of one road opens the siege of the capital.
- Agreed: taking the enemy capital wins the match.
- Comeback: guards grow stronger and taken towns are easier to retake the closer the enemy is to
  your capital.
- Level bands need reshuffling so the towns taken first are the higher level ones.

## PvP rewards (proposed)
Honour for hero kills (less for repeat victims, none for low levels), faction bonuses for holding
the keeps, a war banner from the Pit that must be carried home, trophies from tunnel raids.

## Campaign length and saving (agreed: a longer campaign; characters are saved between matches)
Proposed, not yet agreed:
- A war runs over several sessions, so the war state is saved too: who holds each town and keep.
- A finished war resets the towns. Characters keep levels, spells, gear and honour.
- One character per class per faction, so each side's progress is separate.
- Reuse The Last Lantern's saving (a file on each player's computer, shared at the start). A player
  can edit that file, which matters more in PvP than in co-op.
- Heroes far above an enemy earn no honour from them; consider a level cap in the Pit.

## Solo play (agreed, 2027-01-01)
- Agreed: the war state is saved, captures count only with at least one player on each team, and
  questing and levelling are possible alone.
Proposed:
- Quest creatures and camps scale to the number of heroes nearby, as The Lantern's scaling does.
- Town quests and levelling dungeons work with one to four. Where a dungeon puzzle needs four
  plates, a lone player gets a slower way (a weight, a lever with a timer).
- Agreed: a lone player may try the tunnels and the Pit. Puzzles there need a solo way, and they
  stay hard: scaled, but not made easy.
- Proposed: keeps and town captures still need friends.
- A lone player is not offered a mini boss without warning, and can always go round.

## Rifts (agreed: Lantern-style rifts; each side has its own, entered from its capital)
As in The Lantern (`projects/last-lantern/src/rift.lua`): a token opens a run of five sealed rooms,
each pack waking when the last is dead, with a themed master at the end. A wipe closes it.
Proposed:
- Two separate rift sections off the playable map, mirrored, so both factions can run at once.
- The same pool of themes and the same rewards for both, so neither side gets better loot.
- Alliance gate in Highcrown, Horde gate in Gorehold.
- Open to one to four heroes, scaled to the party.
- Any theme that is the faction's own people is reworded or swapped for that side.

Rift rewards (agreed): beside gear and loot, a clear helps the war, and the party that completed it
gets an extended buff.
Proposed:
- War bonus: town guards of that faction are stronger for a short while. It does not stack, and a
  new clear only renews it, so fighting stays the main way to win.
- Party buff: lasts much longer than the war bonus; only the heroes who cleared the rift get it.
- Agreed: the party buff is lost on death.
