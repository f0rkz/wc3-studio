# The Hollowmere: region design

Status: **draft, not approved**. The four choices under "Agreed" are the user's (2026-12-29); the rest is Claude's
proposal. This replaces the one-map-per-chapter structure in [design.md](design.md) if approved.

## Agreed

- One large region on the largest map size the editor offers, built around Emberwatch village.
- Open hub: several areas around the village, quests in any order.
- Full tabletop d20 combat, with rolls shown as floating text.
- Today's chapter one becomes the first area.

## The region

| Area | Direction | Levels | Main quest | Side quests | Boss |
|---|---|---|---|---|---|
| Emberwatch | centre | - | Home: tavern, smithy, quest givers, camp scenes | Errands for Oren, Maud, Elsbet, Pip | - |
| The Dark Road | south-east | 1-3 | Chapter one as built: Bram, the barrow, the first beacon | The hidden cache | Grave Warden, Snuffer |
| Drowned Village | west | 3-6 | Drain the flooded streets and relight the chapel beacon | Ferry the survivors; the bell under the water | The Ferryman |
| Barrow Downs | north-east | 3-6 | Find which Keeper is missing from the graves | Three sealed crypts; return grave goods, or keep them | The Unburied |
| Witherwood | north-west | 4-7 | Follow the bare footprints | A hunter's trail; a tree that trades | The Hollow Child |
| Keeper's Tower | far north | 7-9 | Opens after three beacons: light everything, or seal the dark | - | The Sleeper |

The three middle areas can be done in any order. Each relit beacon is a place to restart and to travel to, and
changes what the villagers say. Tamsin's part, confronted or watched, carries through.

## d20 rules

**Heroes.** Modifiers come from Might, Finesse, Insight and Resolve. Proficiency is +2 at levels 1-4, +3 at
5-8 and +4 at 9.

**Attacks.** d20 + modifier + proficiency against armor class. A natural 20 always hits and doubles the damage
dice. A natural 1 always misses. Weapons deal dice, such as 1d8 + Might.

**Spells and saves.** Attack spells roll to hit. Area and control spells call a save (Fortitude, Reflex or
Will) against 8 + proficiency + modifier. A successful save halves damage or shrugs off the effect.

**Advantage and disadvantage.** Roll two, keep the better or worse. The lantern drives it: a hero striking from
the fog has disadvantage, creatures striking a hero who is in the fog have advantage, and a creature out in the
dark is 2 harder to hit.

**Prototype (v0.36, `src/dice.lua`).** Attack rolls, armor class, damage dice, crits, the lantern rules and
floating text, for the four heroes and the four creature types. Damage dice are sized to today's health, so
numbers are bigger than tabletop ones. Spells, saves, conditions and death saves are not in it. `-dice` switches
it off, `-rolls` lists every roll.

**Conditions.** Prone, stunned, frightened, poisoned, restrained, marked. Each lasts a number of seconds and
shows over the target.

**Down and dying.** A fallen hero rolls a d20 every few seconds: three successes to steady, three failures to
die. An ally beside them steadies them.

**Checks.** Locks, tracks and conversations roll d20 + modifier in quests.

Combat stays real-time: each swing is one roll. Health, armor class and damage all need new numbers.

## Order of work

1. Prototype the dice on the current map: attack rolls, armor class, crits, floating text. Play it.
2. Make the big base map in the editor and test how the fog, terrain generator and frame rate cope.
3. Move chapter one onto it.
4. Add one new area at a time, each playable before the next.

## Risks and unknowns

- The largest size has not been read from the editor yet. A region that size is many times today's map.
- The fog is made of many small weather patches. It will likely need to follow the party instead of covering
  the whole map.
- Saving and loading is untested, and a long region needs it.
- Misses slow fights down; armor class has to be kept low enough to stay lively.

## Quests (v0.44, `src/quests.lua`)

Asked for by the user: an NPC hook, tracking in the journal, rewards for each player who takes part. One main
quest (Old Tamsin) and three side quests (Oren, Elsbet, Pip) so far. Quests are shared by the party. A player
is rewarded if one of their heroes was near when the quest was taken or a step was met, or hands it in.

## Region base map (2026-12-29)

`base/region.w3m`: 480 x 480 (the largest the editor offers), Ashenvale, Lua, four user players with start
locations near the middle, melee setup off, header marker in place. World coordinates run about -30720 to 30720.
The project still builds from `base/base.w3m`. Before switching: the terrain tool has not been run on this size,
and today it would fill the whole map with trees.

## Layout plan (2026-12-29, draft)

[region-plan.svg](region-plan.svg). Changes from the table above, not yet approved: the Dark Road runs north from
Emberwatch (it is already built that way), Barrow Downs lies east, and three more towns have inns: Ferry
Landing, Cairn Cross and Greyfold. Only the middle of the map is walkable; the rest is forest, mountain and water.

## Chapter one on the big map (v0.47)

`project.json` now builds from `base/region.w3m`; the chapter keeps its old coordinates. `layout.json` bounds were
widened to close the forest ring, and a `wilds` route check keeps the empty land unreachable. It loads and the
village draws in game. Not checked: frame rate over time, the rest of the chapter, the minimap (shows the whole
empty region). To go back: set `base` to `base/base.w3m` and regenerate the terrain.

## Drowned Village (v0.48, `src/drowned.lua`), built, not yet played

Road west from Emberwatch to Ferry Landing (inn, The Ferry Rest; Hesta, Brother Aldo), then the village. Two
guarded winches open the flood gate (layout gate 4) to the chapel ward; the Ferryman; the chapel beacon. Side
quests: three survivors, the sunken bell. Water cannot be drained at runtime, so the gate stands for the
draining. No fast travel yet. Testing: `-go landing`, `-go drowned`, `-go chapel`, `-drown` finishes a step.

## The whole region (v0.50), built, not yet played

Emberfast castle in the south (`src/castle.lua`): guards, waves of lesser undead, source in the bone pit.
Barrow Downs, Witherwood, Greyfold and the Tower (`src/region.lua`). Fog only in afflicted circles
(`AFFLICTED` in `00-main.lua`), lifting when each area is dealt with (user asked, 2026-12-29).
Testing: `-go castle|pit|downs|witherwood|greyfold|tower`, `-pit`, `-beacons`.

## The Barrow Crypt (v0.54), built, not yet played

Level changes stay inside the one map (user asked, no new lobby): `layout.json` "dungeons" rectangles are solid
rock except their listed rooms, and the whole party is moved there by a stair (`src/crypt.lua`, `-crypt` to jump).

## Five dungeons (v0.55), built, not yet played

User: fill the world with dungeons, lore, quests and things to level with. All in `src/dungeons.lua` (replaces
crypt.lua): crypt, vault (chapel), roots (Witherwood), under (Emberfast), archive (Tower). Each boss gives a
relic and a boon (2 attribute + 1 spell point); hero cap raised to 20 (`gameplay.txt`). Story thread: Tamsin
lost an apprentice, Lise, to the fog; the lamps keep the Sleeper asleep. Jump with `-vault`, `-roots`, etc.
