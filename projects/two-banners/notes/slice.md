# First playable slice (v0.3.0, 2027-01-02)

Build: `node projects/two-banners/terrain.js`, `node projects/two-banners/make-base.js`, then
`node toolkit/build.js two-banners --install`. After changing heroes or spells in `kits.js`, run it first.

In: eight heroes with their three level 1 spells and two level 4 spells (R and F), d20 attacks, spell attacks and saves, repeat saves,
mana, rage and stamina, two shared quests in Eagle's Rest and Sunscar, road camps that reroll,
levels to 5, capital healing, reviving, camera lock (L), a buff and debuff bar for the selected unit
(spell icon, time left, next repeat save on mouseover).
Every spell has its own effect model and its own casting animation (`spells.lua`, LOOK and CAST).

Test chat commands: `-class 1..8`, `-level n`, `-go <place>` or `-go camp n`, `-rolls`, `-buffs` (sample effects on your hero).

Seen in game (single player, v0.1.0 and v0.1.1): hero choice, capitals, Eagle's Rest, Mountain King,
Archmage, Warlock, Blademaster, rage, stamina, Blizzard saves, both companions, the egg quest from
start to reward, gnoll kills counting.

Not tested: Paladin, Ranger, Tauren, Shadow Hunter; the Horde quests; the kill quest turn-in; falling
and reviving; road camps up close; PvP; more than one player; v0.1.2's lower creature health.

Not built: keeps, capture, tunnels, Pit, rifts, saving, spells past level 4. Only Eagle's Rest and
Sunscar have quests and hunting grounds.
