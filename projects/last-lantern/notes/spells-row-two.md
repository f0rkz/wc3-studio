# Four more spells per class

Status: **approved and built in v0.38, not yet tried in game** (2026-12-29). Third row of the command card, keys Z X C V. Z, X and C unlock at
level 4; V is a second ultimate at level 8. Saves are d20 + bonus against 8 + proficiency + modifier.

| Class | Z | X | C | V (level 8) |
|---|---|---|---|---|
| Protector | **Shove:** knocks a foe back and prone (Fortitude) | **Guard:** an ally's next hits land on you instead | **War Cry:** allies nearby attack with advantage | **Last Stand:** you cannot fall below 1 health for 8 seconds |
| Paladin | **Cleanse:** heals an ally and holds the fog off them for a while | **Blessing:** an ally adds 1d4 to attacks | **Turn the Restless:** undead nearby flee (Will) | **Dawnward:** a circle no fog creature can cross |
| Mage | **Misty Step:** a short blink | **Slumber:** creatures in an area sleep until struck (Will) | **Ward:** an ally gains +4 armor class | **Chain Lightning:** leaps between five foes (Reflex halves) |
| Scout | **Aimed Shot:** one shot with advantage and double dice | **Volley:** a cone of arrows (Reflex halves) | **Raven:** reveals a far spot, even in deep fog | **Moonlit Hunt:** your hits on marked foes always crit |

Each class gets one spell that leans on advantage or armor class, one that helps the party and one that
controls or repositions. None is needed to finish a puzzle or boss, since a party may lack a class.

## As built

Cleanse and Blessing differ from the draft: heroes have no conditions to end, no death saves and no saves of
their own yet. Saves and conditions are in `src/dice.lua`; the spells are in `src/spells-more.lua`.
