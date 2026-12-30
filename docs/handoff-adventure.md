# Handoff: a new four-player adventure

Written 2026-12-28. Start here, then read `CLAUDE.md`, `README.md` and `docs/`.

## Goal

A co-op **adventure for up to four players** on the Warcraft III Reforged engine (3.0.1), built with this studio.
It is a new project, separate from Stormwind Siege. The user asked for nothing more specific yet: **agree the
design before building.**

## Questions to settle first

- Setting, story and tone. An original story, or in the Warcraft world?
- One map, or several chapters (see "What co-op campaigns can do")?
- Session length, and how many chapters for a first release.
- The mix of exploration, combat, puzzles, quests and boss fights.
- Heroes: classes, progression, loot, and what happens on death.
- A first slice small enough to play with friends early.

## The people

Three play together, with room for a fourth. They give feedback after playing, often with screenshots' worth of
detail. Preferences shown while building Stormwind:

- Scenery should look organic and lived-in, not uniform or mechanical. Readable roads, sparse greenery over mud.
- Native building menus rather than shop dialogs for upgrades. Allied troops act on their own.
- Controls must be deliberate (portals and levers that fired by walking past were a problem).
- Heroes must be easy to find again after reviving.
- Builds must be easy to tell apart: a version number in the map name and welcome message.
- Loot in four rarities and vendors that buy and sell went down as ideas worth keeping.

## Toolset

| Need | Use | State |
|---|---|---|
| Check / build a map | `node toolkit/build.js <project> [--install]` | Works |
| Same from Claude | `wc3-studio` MCP server (`.mcp.json`) | Tested except `launch_map` |
| Top-down preview | MCP `preview_project` | Works |
| Carry heroes between maps | `library/save/hero-save.lua` | Works solo; see below |
| Playtest | Screen control of the game (`docs/in-game-testing.md`) | Works, needs the user's screen |

Examples to copy: `projects/stormwind-siege` (a full game: waves, gates, portals, militia, town, loot, vendors,
class choice) and `projects/save-test-1` / `-2` (the smallest possible chapter maps).

## What co-op campaigns can do

As far as we know the level-change command and custom campaigns do not work in multiplayer (not confirmed for
3.0). The approach agreed with the user as a suggestion, not yet decided: one map per chapter, several acts inside
each, heroes saved to each player's computer between chapters.

Tested with one player: level, experience, gold, items, charges and skills carried from chapter 1 to chapter 2.
The game reads a save only once per map. **Untested: two or more players** (sync, desync), and test maps v0.2.
Settle this before relying on chapters. The save code knows only four hero classes and one save slot.

## Gaps to plan around

- **No way to make a new map from nothing.** A project needs a base map. Make one in the World Editor (size,
  tileset, player slots), or reuse Stormwind's as the save tests do.
- **No reusable terrain generator.** Stormwind's came from one-off scripts in `archive/`. An adventure needs
  regions, paths and set pieces, so a generator is likely the first tool to build. `library/doodad-catalog.json`
  lists placeable objects.
- The build replaces files in the base map but cannot add new ones (custom art, sounds).
- Custom units, items and abilities (object data) have not been tried.
- Stormwind's systems live inside its project; move what you reuse into `library/`.
- Pathing for tool-made terrain is derived by the build; list `routes` in `project.json` to check it.

## Repository state

Branch `feat/mcp-server` is checked out, one commit ahead of `main`. The save system, both save-test projects,
the `mapDir` / optional-`routes` change in `toolkit/lib/project.js`, this file and a note in
`docs/in-game-testing.md` are **not committed**. Untracked old scratch files at the top level are excluded locally
and are not part of the studio.
