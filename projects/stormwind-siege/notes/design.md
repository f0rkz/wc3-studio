---
name: wc3-siege-game-design
description: Agreed gameplay design for the Stormwind siege map and the state of the first playable slice
metadata:
  node_type: memory
  type: project
  originSessionId: 96cf7ca5-60a4-4fbe-9a79-a06ad664aacc
  modified: 2026-12-28T00:14:08.753Z
---

User agreed on 2026-12-27: waves attack the city walls first (only gates and purpose-built weak sections breach), then critical buildings; 10 waves, bosses at 5 and 10; hero-only portals out past each gate; two barracks per player district plus inner ones waking on breach; troops fight on their own, steered by native rally points; survivors guard and become veterans, about 24 troops per player cap; each critical building grants something that is lost with it; rebuild between waves for gold; game over when the keep falls; unclaimed districts get half-strength barracks and waves shrink.

**Why:** the user wants the fight to fall back through the city and surviving troops to matter.

Second group feedback (2026-12-27): guard too small and waves unbeatable (rebalanced in `-coop3`, plus upgradeable gate watchtowers); wants more defense points and walls, and the city as a tiered castle rising to a last-stand point, "Minas Tirith but Stormwind" (user approved starting with a ramp test: `RampTest.w3m` has variants A-D plus plateau E for an editor-made ramp; w3e point flag 0x40 = ramp; user then said "Build the castle"). Built as `StormwindCastle.w3m` (untested) by `mkcastle.js` -> `castle.js`, checked by `castlecheck.js`; three cliff levels, inner gates on ramps that wardens auto-close, portals between levels. Then (2026-12-27) user asked: intact buildings only, homes with HP that undead attack, citizen stat with fleeing, no fires/craters unless overrun, blight for overrun areas with capture to retake. Built as `StormwindCastle2.w3m` (hero menu broken: missing `raiseTowers`; fixed in `StormwindCastle3.w3m`, played by Claude: waves too easy solo, homes never attacked): `homes.js` (from `mkhomes.js`) plus town section in `siege.lua` (ncb3-5/ncb9-b units as homes, 8 districts). Three of them playtest together. First co-op playtest was fun (2026-12-27); feedback: fewer and uncontrollable defenders that patrol and respond to attacks, loot in four rarities plus vendors, enemies must fight defenders outside gates, ten waves with a lesser boss each and hard major bosses, attacks from random directions. All implemented in `StormwindSiege-coop2.w3m` (untested; `update-script.js` swaps `siege.lua` into an existing map). **How to apply:** current slice is `siege.lua` in `StormwindSiege-coop.w3m` (class-choice dialog, 4 player slots patched into w3i by `slots.js`, town owned by a shared "City Guard" player 8; Trade district, south gate, 3 waves), not yet playtested; the earlier solo `-playtest` map saved fine; the full city, four players, weak wall sections and the older upgrade tree come after the user judges the feel. See [[wc3-undead-siege-map]] and [[wc3-map-file-tooling]].

User approved "raiders" (2026-12-27): every third wave unit skips soldiers and sacks homes/citizens in one announced district (`StormwindCastle4.w3m`). Boss then stalled outside the broken south gate; `StormwindCastle5.w3m` adds walk-through-the-opening logic (untested). Raiders damaging homes not yet seen in game.

Claude playtest of Castle6 (2026-12-27, Archmage, 3 waves beaten): revive camera, raiders (citizens die), blight and retaking all work; no homes lost yet. User wanted portals "more deliberate": `StormwindCastle7.w3m` makes portals and gate levers require standing still 2 s (checked in game). Open: south gate lever sits where you defend; vendor items locked early by restock delay; waves easy (22-troop cap).

`StormwindCastle8.w3m` (2026-12-27): levers beside gates, south statue removed, guard cap 16 / muster 30s / more undead, districts need 5 deep undead for 20s with warning, vendors rebuilt (purchase checked). Balance not yet playtested.

Playtest builds are now named `StormwindSiege-v0.N.w3m` (name/description in war3map.wts plus welcome line). v0.10 (2026-12-27) widens the harbour shore after undead jammed there (`wc3-tools/widen.js`); not yet seen in game.
