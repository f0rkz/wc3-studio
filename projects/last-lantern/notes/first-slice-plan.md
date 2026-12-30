# First slice plan: the first expedition

Status: **approved** (2026-12-28), follows [design.md](design.md). Nothing here is built yet.

**Question it answers:** is carrying one lantern through the fog fun for three players?

## What the players do (about 20 minutes)

1. **Camp:** pick a hero; a short briefing; take up the lantern.
2. **Trail:** a winding forest path. The fog is introduced safely, then the first fights.
3. **Fork:** a side path to a hidden cache with one uncommon or rare item.
4. **Beacon puzzle:** two pressure plates far apart must be held together to open the way. One hero goes
   without the lantern unless the party sets it down between them. Works with 2, 3 or 4 players.
5. **Mini-boss:** a fog creature that snuffs the lantern's reach for a few seconds; the party closes up, or
   drags it to braziers they light.
6. **End:** light the first beacon, the fog rolls back, victory message and a request for feedback.

Not in this slice: saving, trader, story choices, the other chapters.

## Build steps

1. **Base map (done 2026-12-28).** New map, 96x96, Ashenvale, Lua script, four human players with start
   locations, the line `-- Last Lantern` in the map's custom script header, saved as
   `projects/last-lantern/base/base.w3m`. Claude gives click-by-click steps. Check: the studio builds it unchanged.
2. **Mechanics test room.** Lantern item, fog damage, reduced sight and the revive rule on flat ground.
   Check: Claude tries it in game solo. This is where an idea that doesn't work shows up cheaply.
3. **Terrain generator** in `toolkit/`: paths, clearings, dense forest edges and set pieces from a short layout
   description, writing terrain, doodads and pathing, with `routes` checks. Check: top-down preview, which you
   look over before anything else is placed.
   Drafted 2026-12-28, waiting for that look: `node toolkit/terrain.js last-lantern` reads `layout.json`,
   writes `map-expedition/` and draws `builds/layout.svg`. The project still builds the flat test room from
   `map/`. Not yet seen in game. Flat ground only.
4. **Game script:** hero pick, encounters scaled to player count, puzzle, mini-boss, checkpoint, end.
   Debug chat commands to skip between sections so it can be tested alone.
5. **Solo playthrough** in game by Claude, fix what breaks, then a numbered build for the three of you.

## Alongside: saving with two players

At the group session, also run `save-test-1` then `save-test-2` with two or three players and note whether
everyone gets their own hero back and whether anyone disconnects. It takes a few minutes and settles the
largest risk before chapter work starts.

## Done when

- The three of you can finish it together without a script error, desync or getting stuck.
- You can say whether the lantern is fun, annoying or ignored, and roughly how long it took.

## Limits

- Puzzles and boss behaviour can only be proven in game, and Claude alone cannot test true multiplayer.
- Playtesting by Claude needs your screen while the game runs.

## Expedition built (v0.23)

`src/expedition.lua` holds the run: hero pick, five fights sized to the party, the two plates, two braziers,
the Snuffer and the ending. `src/cinema.lua` plays the opening (Old Tamsin) and beacon scenes; Esc skips.
Test chat: `-party`, `-go <place>`, `-gate`, `-win`, `-tough`.

Checked in game, one player: hero pick, opening scene and skip, glade fight, a plate's rune, gate opening and
level 6, the Snuffer drawing in the light and calling ghosts, a brazier lighting, beacon, ending scene.

Not checked: the other fights and the Keeper's Charm, both plates held by two players, killing the Snuffer
without `-win`, wipe and reset, a whole run on foot, run length, multiplayer.
