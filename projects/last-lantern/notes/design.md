# The Last Lantern: design note

Status: **approved by the user** (2026-12-28), including the proposed sections. "Agreed" sections come from the user's answers.
"Proposed" sections are Claude's suggestions and can all be changed.

## Agreed

- **Game:** co-op adventure for up to four players, Warcraft III Reforged. Three friends play, room for a fourth.
- **Setting:** an original tale using the game's art. A creeping fog is swallowing a forest frontier. From a
  lantern-lit camp the party goes out, relights old beacons and finds who put them out.
- **Structure:** one map per chapter. Every chapter starts in the same camp, changed to reflect progress.
- **Length:** 45-60 minutes per chapter. First complete release: three chapters.
- **Focus:** exploration and secrets, boss fights, quests and story choices, co-op puzzles.
- **Heroes:** four distinct roles, one of each, standard abilities, kept from chapter to chapter.
- **Light:** one shared lantern, carried by one hero at a time. Fog hurts heroes far from its light. It can be
  set down or handed on.
- **Death:** a fallen hero is revived by an ally standing beside them. If all fall, restart at the last lit beacon.
- **First slice:** a first expedition of about 20 minutes, without saving.

## Proposed

### Heroes

| Hero | Role | In the fog story |
|---|---|---|
| Mountain King | Protector: stuns, holds the front | Holds ground while others work |
| Paladin | Healer and reviver | Revives faster than others |
| Archmage | Damage and crowd control | Water Elemental can stand on a pressure plate |
| Blademaster | Scout: Wind Walk | Slips ahead to look, but cannot go far from the light |

With three players one hero is missing, so **no puzzle or boss may require a particular hero**. Hero abilities
only offer easier or extra routes, mainly to secrets. Enemy numbers and boss health scale with the player count.

### The lantern and the fog

- The lantern is an item in the inventory, so dropping and handing it over are deliberate native actions.
- Its light is a clear circle around the carrier or around where it was set down. Inside is safe.
- Outside, a hero has a few seconds of grace with a warning, then takes steadily rising damage.
- If the carrier falls, the lantern drops where they fell and keeps burning.
- A relit beacon makes a permanent safe area and is the restart point.
- Fog creatures are stronger outside the light, so fights have a "pull them into the light" choice.
- The tension to build on: splitting up is rewarding (two plates, a cache) but someone goes without light.

### Look of the light and fog (agreed in the test room, v0.9)

- The lantern shows as a real torch in the carrier's hand, standing on the ground when set down. No bubbles, rings or orbs.
- Fog is real grey fog in small patches: clear in the light, thin just outside it, thick farther out.
- No black fog of war. A dusk sky, with an orange light on every torch.
- Fog creatures are invisible until light reaches them.

### Progression and loot

- Level and experience, skills, gold and items carry between chapters. The lantern does not.
- Loot in four rarities. A trader at camp buys and sells.
- No custom items or abilities in chapter 1.

### Story outline

- **Home:** Emberwatch, the last lit village in the Hollowmere valley (a village, not a wild camp: asked for by the user, 2026-12-29).
- **Chapter 1, The Dark Road:** reach the first dead beacon and learn that it was snuffed by hand, not by the fog.
- **Chapter 2, The Drowned Village:** follow the trail of a Keeper of the beacons; villagers to rescue or
  questions to chase.
- **Chapter 3, The Keeper's Tower:** the old Keeper put the beacons out, because their light was slowly waking
  something beneath the valley. The party chooses: relight everything and fight it, or let the fog stay and
  seal it.
- Choices are decided by party vote in chat or by who performs the act, and are remembered in later chapters.

### Character sheet and attributes (tried in game and kept by the user, 2026-12-29)

- K or a button opens a character sheet. Two points per level, and two to start with.
- Might, Finesse and Insight give +3 Strength, Agility and Intelligence. Resolve gives a second more grace in
  the fog and 2 less fog damage a second. Numbers can still be tuned in play.

### Spellbooks and class kits (2026-12-29)

Agreed: a spellbook window where points are spent; learned spells are ordinary ability buttons. The standard
Warcraft abilities are all replaced. Roles are clear but flexible. This replaces "standard abilities" and
"no custom abilities in chapter 1" above, and the Water Elemental idea for pressure plates.

Proposed, not yet approved: three spells and one ultimate (level 6) each, on Q W E R. One spell point a
level, three ranks per spell, one for the ultimate.

| Hero | Q | W | E (covers another job) | R |
|---|---|---|---|---|
| Mountain King, protector | **Challenge:** nearby foes must attack him | **Shield Slam:** stuns one foe | **Hearth Ale:** heals himself and allies beside him a little | **Unbroken:** allies nearby take much less damage for a while |
| Paladin, healer | **Mend:** heals one ally | **Vigil:** heals everyone in a circle over time | **Rebuke:** damages and briefly stuns a fog creature | **Daybreak:** big heal, and raises a fallen ally at range |
| Archmage, damage and control | **Firebolt:** heavy damage to one foe | **Frost Ring:** damages and slows an area | **Flare:** throws light that reveals creatures and holds back fog for a few seconds | **Firestorm:** burns a large area |
| Blademaster, scout | **Shadow Step:** leaps to a spot and is briefly unseen | **Marked Prey:** a foe takes more damage from everyone | **Snare:** roots foes that cross it | **Thousand Cuts:** strikes every foe around him in turn |

Approved 2026-12-29, with low mana costs (our own abilities set them): about 30-60 a spell, more for
ultimates. Mend comes first, to prove the chain: `abilities.json` for values, `src/spells.lua` for effects.
All sixteen are built and were cast in game (v0.20); their exact numbers and durations are unmeasured.

### Hero swaps (2026-12-29, asked for by the user)

Jaina (`Hjai`) replaces the Archmage, and the Warden (`Ewar`) replaces the Blademaster. Roles and spell kits
are unchanged; where this note says Archmage or Blademaster, read Jaina and Warden.

## Open questions (not needed for the first slice)

- Whose progress counts when saves differ between players (suggestion: player 1's).
- A player who joins at chapter 2 or 3 without a save (suggestion: start at the chapter's level).
- Voice of the story: on-screen text only, or also the game's cinematic dialogue with portraits.

## Risks

- **Saving with two or more players is untested.** Chapters depend on it. Test it early (see the slice plan).
- The fog effect, sight reduction and lantern item have not been tried. The slice tests them first.
- The studio has no terrain generator and cannot make a map from nothing.
- The build cannot add new files, so no custom art or sound.

Class names, used everywhere in game: **Protector** (Mountain King model), **Paladin**, **Mage** (Jaina), **Scout** (Warden model).
The Scout is now Sylvanas as a living ranger (unit Hvwd), ranged; Thousand Cuts became Arrow Storm.

## Mystery (v0.28)

Six finds along the road (`src/lore.lua`) point at Old Tamsin: cut wicks, an empty grave, a warning about
"the Sleeper", a journal page and a satchel with Tamsin's name. Finding the satchel adds a line to the ending.
Settled by the user: Old Tamsin is the suspect. Later chapters build on this.

## Waystones

Every waystone is built the same way. Follow this for a new village.

- It stands at the edge of town, outside the buildings and out of the fog, never in the middle.
- Its shrine: six stone columns open to the south, a 384 square of rock floor and two torches.
- A place named `shrine_<village>` in `layout.json` gets the columns. The floor is a `paved` entry, and the
  village's `stone` offset in `src/travel.lua` puts the statue and torches on the same spot.
