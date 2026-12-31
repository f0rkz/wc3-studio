# Playtest feedback (recorded 2026-12-30, about v0.60)

The group's notes, grouped. Status refers to v0.72. **Nothing from v0.70 on has been seen working in game yet.**

## Bugs
| Feedback | What was done |
|---|---|
| Fog isn't lifting after lighting the beacon | Fog patches are now rebuilt when an area is cleared, not just switched off. Cause not confirmed. Mist doodads placed in the terrain are scenery and stay. Reported again in the Drowned Village: seen on screen at the lit chapel beacon (likely v0.89). v0.90.1 switches fog weather off before removing it, on the theory that removing it while on leaves it drawing. Not yet seen in game. |
| Cannot find the barrow beacon | It stood inside solid forest. Moved into the Downs clearing; pinged on the minimap once it can be lit. |
| Gates shouldn't be able to be destroyed | Gates are invulnerable. |
| Everyone on one team, no PvP | Players are allied and on one team from the start. |
| Cutscenes during combat | All units freeze and heroes are invulnerable until the scene ends. |
| Disconnect loses progress | See "Joining and resuming". |

## Balance
| Feedback | What was done |
|---|---|
| Tunnel Warden AOE too strong | Slams take 28 percent of a hero's health (was a flat 360), with a longer warning. |
| Level 15 makes everything easy | Creatures and bosses scale with the party's average level, including their dice damage, which ignored level before. |
| Ferryman too easy; wants attacks like the first boss, with ground to stay out of: "something more than stand there and hit someone" | Ground slams, lingering pools of black water (v0.72) and a second summons. |
| Paladin needs things to do against undead | Mend, Vigil and Daybreak also harm undead. |
| Vigil needs a drawn effect | Gold circle and lights on the ground while it lasts. |

## World and interface
| Feedback | What was done |
|---|---|
| Dungeon entrances instead of levers | Cave mouths on stairs and crypts. |
| Ferry needs water | A large lake south of Ferry Landing. |
| South undead should rise from a corrupt graveyard | Added where the waves appear. |
| Tombstone where a hero falls | A gravestone marks the spot until revived. |
| Fast travel between villages | Waystone statues, attuned by walking up. |
| Scroll home | "Scroll of Homecoming" in the bag returns a hero to the last village visited. |
| Notices top right instead of chat | Toast notices. |
| Important messages themed as letters | Letter window. |
| Snuffer puzzle unclear | A letter explains it when the hall gate opens; braziers say to right-click. |

## Systems
| Feedback | What was done |
|---|---|
| Equipment screen, bag grid, rarities, drops, weapon and offhand | Bag and gear window (I): seven slots, 24 cells, four rarities, class weapons. |
| Nothing to spend gold on (16k at the end) | Hirelings at five camps, supplies, and sealed chests of gear. |

## Added on 2026-12-30, after the first round (v0.73)
| Feedback | What was done |
|---|---|
| Pip too close to the waystone, both menus open | Waystones, traders, Oren and Ilsa moved so no two walk-up windows reach the same ground. |
| Two kinds of items is confusing: the inventory should be a hot bar staged from the bag | Everything goes to the bag. "To hot bar" puts supplies in the item slots. The tavern shop is gone; traders sell into the bag. Old stat items are now gear. |
| The lantern could sit in the offhand; shields and special arrows | Picking up the lantern puts it in the offhand, and that offhand's bonuses wait until it is set down. Offhands now differ: three shields or books a class, and flame, frost or silver arrows for the Scout. |
| An intro before the class is chosen, with the theme, regions and combat | A tour of the valley (Esc skips it), then a title card explaining the game. |
| The torch stuck in the hand should be a flame of light that follows, perhaps a spirit flame | Now the Spirit Flame: it circles its bearer restlessly, like a captured spirit. The game keeps the name The Last Lantern. |
| Having to remember to save is a poor experience | Saves on level, gear, supplies, spells and story changes, and every 20 s. |
| Gear that raises damage and healing and shortens cooldowns, per class | Head, chest, gloves and cloak can drop as class pieces with spell power or haste. |
| The rest offer repeating while Well Rested was confusing | No offer while the buff lasts; one short note the first time you come back. |
| More gear, with different rarities and bonuses | A Legendary rarity with named pieces, and 16 random bonuses; more of them the rarer the piece. |
| Loot should be swords and potions on the ground with names, like Diablo | Drops lie on the ground with a coloured name and are taken by walking over them. The game has no potion model, so draughts are tinted rune stones. |
| Mercenaries should benefit from area heals | Vigil, Hearth Ale, Daybreak and Unbroken reach hired soldiers. |
| The Grave Warden fight was a narrow lane among the trees | The barrow is now underground: a wide stone floor with a ring of columns. |
| There should be an empty grave or crypt entrance to go into | A crypt door stands at the open grave; right-click it to go down, or to rejoin the others. |
| Better beacons: a large obelisk whose top erupts in flame | Every beacon is now a tall obelisk; lighting it sets the top ablaze. |
| Loot should be per player, droppable, and picked up by clicking | Drops are seen and taken only by their owner; right-click to pick up; Drop in the bag puts an item down for anyone. |
| Music should fade when tracks change | The old track fades out over about a second, then the new one fades in. |

## Joining and resuming
Warcraft III does not let a player join or rejoin a game already running, so a map cannot add hot joining.
Instead: a leaver's hero and gold pass to a remaining player, and every player's hero and the campaign state are
saved to their own computer. In the next game, picking the same class restores the hero, and the world takes the
furthest progress of anyone in the party. **Untested with two or more players.**

## Not done yet
- Much more content (new quests, areas, chapters).
- A second map that loads these saves.
