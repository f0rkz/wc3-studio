# Patch notes

## v0.104.1

- A dungeon stair up, and the way out of the rift, no longer wait for a hero who has already left. That hero also stays where they are.

## v0.104

- The two braziers in the Snuffer's arena are now small beacons, dark until you light them.
- Loot lies on a ring in its quality's colour, has a larger name, and can be clicked by the ring or the name. Everything you receive is written in the message log (F12).
- Hired soldiers are yours to order. An ordered soldier stays where you put it until your hero is far off, then follows again.
- Cooldown buttons should now show ready only when the spell is.
- The Grave Warden drops loot as a boss does. Loot left in the barrow, or in a closing rift, comes out with you.
- Wrong levers at the mill can no longer raise creatures without end.
- The inn says how long until you can rest again.
- The back road and the ford to the mill are named. Frost Ring says how wide and how far. A Scout's frost arrows no longer end its slow early.
- Clearer words for the clearing levers, a wipe, a valley made anew, the first cut wick and Elsbet's request. An enemy selected for the first time prompts you to press F1.

## v0.103.1

- Dawnward and Shove can no longer drive creatures up walls. They stop at the foot.

## v0.103

- The rift is dressed for whoever holds it: each of the twelve themes has its own floor and set pieces.

## v0.102.2

- Waking after a wipe now runs by itself, so a fault elsewhere cannot leave the party dead.

## v0.102.1

- A script fault can no longer stop a fallen party from waking, and it is now printed in the chat.

## v0.102

- Every item has an icon that fits its name: caps, helms and crowns no longer look alike.

## v0.101

- Entering the rift sets the Spirit Flame down by the entrance, so its carrier has the use of their offhand. No fog harms anyone there.

## v0.100

- Each opening of the rift is now one faction, twelve in all, each led by a master of its own. None comes back until you have seen the rest.
- Dice now roll in the rift, both ways: your hits, Aimed Shot and the creatures' own attacks.

## v0.99

- The rift's creatures are different every time: each one is drawn on its own when the rift opens, from demons, the dead and worse.

## v0.98

- Heals are rolled: one in ten is a critical and heals twice as much.
- Spell mastery: once a spell is at its top rank, up to five more points can go into it. Each adds 10 in 100 to its damage and healing and readies it 4 in 100 sooner.
- The Paladin's Cleanse is now **Greater Mend**: a very large heal on a long cooldown. Points already spent carry over.

## v0.97

- **Shrine of Return**, west of Emberwatch: undoes every quest, dungeon and beacon so they can be played again. Heroes keep levels, gear, gold, names and waystones. The game ends, and you start the map again.
- **Rift shrine**, south of Emberwatch: buy a summoning token for 1000 gold from the acolyte beside it and take the party into five rooms of demons with a master at the end. Which master is a matter of luck. Fall there and the rift closes.

## v0.96.1

- The Emberfast and Wickmere waystones have moved out too: Emberfast's is outside the north wall, Wickmere's on the north-west edge of town.

## v0.96

- Every waystone now stands in a lit shrine of stone columns.
- At Emberwatch, Ferry Landing, Cairn Cross and Greyfold the shrine has moved just outside town. Follow the short path. At Emberwatch it lies east of the village.

## v0.95.1

- The Character, Spells and Journal buttons no longer lie over the open bag. Their keys still work.

## v0.95

- The bag shows what would change if you equipped a piece: gains in green, losses in red. Rings and trinkets are compared with both you wear.
- A sign in the corner of each bag cell marks gear that is better, worse or a mix.
- Item descriptions are written out one bonus to a line.
- Arrows no longer claim to make spells stronger.

## v0.94.2

- `-tile` can now go down to 64, to try finer fog.

## v0.94.1

- Fog is made of smaller patches, so the light cuts a finer shape out of it. `-tile 256` brings back the old size.

## v0.94

- The forest has groves of much taller trees, a few dead ones, and deadwood where the dead hold the land.

## v0.90.1

- Fixed fog that could stay on the ground after the light or a lit beacon should have cleared it.
- Fog lifts as soon as a beacon is lit, not after its cutscene.

## v0.90

- Name your hero: type `-name` and a name. It shows on the hero and in messages, and is saved with them.
- The mage's Firestorm now shows its fire and her casting motion.

## v0.89

- Picking up a draught or scroll you already carry now says so, with how many you have.

## v0.88

### Jewellery
- Two ring places and two trinket places in the bag and gear window.
- Rings (attributes and weapon damage) and trinkets (health and mana) drop with the same five qualities and bonuses
  as other gear. Any class can wear them.

## v0.87

### Wickmere
- A new, larger town south of Cairn Cross, struck by fever, with a waystone, traders, hirelings and an inn.
- **Fever in Wickmere:** gather three kinds of herbs from the meadows around the town.
- **Rats Below:** clear the rat nests out of three cellars.
- **The Source:** once both are done, end the Rat King in the old cistern and cure the town.

## v0.86

### Defence quests
- **The Sealed Tomb** (Barrow Downs): guard Sister Ansa through five waves while she sings the seal open.
- **Cairn Cross Holds** (Cairn Cross): defend the village hall from waves on three roads.
- A defence fails if what you guard is destroyed, or the whole party falls. It can be tried again shortly after.

## v0.85

Everything since v0.60, built from the first group playtest. **Not yet tested in game**, so please report what
breaks. Use the same version for everyone in the game.

### Gear, loot and the bag
- New bag and equipment window (**I**): seven slots (head, chest, legs, gloves, cloak, weapon, offhand) and 24 cells.
- Five rarities: Common, Uncommon, Rare, Epic and Legendary, with 16 random bonuses. Rarer pieces carry more.
- Spell gear for each class adds spell power or shortens cooldowns.
- Weapons can only be used by their own class.
- Offhands differ: shields and books, orbs for the Mage, and flame, frost or silver arrows for the Scout.
- Loot lies on the ground with a coloured name. Each drop is yours alone; **right-click** it to pick it up.
- **Drop** in the bag puts an item on the ground for a friend. `-loot` switches to the classic loot models.
- The six item slots are now a hot bar that you stage supplies into from the bag.

### Heroes
- The lantern is now the **Spirit Flame**, a captured spirit that circles whoever carries it. It sits in the offhand,
  and **Set flame** leaves it on the ground.
- Paladin: Mend, Vigil and Daybreak now also harm the undead. Vigil draws its circle on the ground.
- A gravestone marks where a hero fell.

### Villages and gold
- Waystones let you travel between villages you have reached.
- Hire soldiers at five camps. Area heals and protections reach them.
- Traders sell supplies, plain gear and sealed chests.
- The **Scroll of Homecoming** returns you to the last village you visited.
- Inns no longer offer a rest while you are still Well Rested.

### World
- Obelisk beacons that erupt into flame when lit.
- The Grave Warden now fights in a stone barrow with columns, entered by a crypt door at the open grave.
- Dungeons are entered through cave mouths instead of levers.
- A lake by Ferry Landing, and a corrupted graveyard where the undead rise at Emberfast.

### Balance
- Creatures and bosses grow with the party's level.
- The Tunnel Warden's slam now takes a share of your health, with a longer warning.
- The Ferryman has ground slams, pools of black water and a second summons.

### Saving
- Your hero and the story are saved on your own computer, separately for each class, and saving is automatic.
- Choose the same class in a later game to carry on. `-save` saves now; `-fresh` starts over.
- If a player leaves, their hero and gold pass to someone who stayed.

### Story, sound and interface
- An opening tour of the valley (**Esc** skips it) and a title card before you choose a hero.
- Original music for regions, fights and bosses, fading between tracks. `-music off` silences it.
- Notices appear top right instead of in chat, and important messages arrive as letters.
- Heroes cannot be hurt during cutscenes.

### Fixes
- Gates can no longer be destroyed.
- The barrow beacon was hidden inside forest and can now be found.
- All players start on one team, so there is no player-versus-player.
- Fog should now lift when an area is cleared. The cause was not confirmed.
- Menus from people standing close together no longer open at once.
