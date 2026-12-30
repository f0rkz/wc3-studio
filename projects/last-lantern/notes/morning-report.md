# Overnight report, The Last Lantern

**Play `LastLantern-v0.29`.** Nothing is committed.

## The goal I set
Add things to find along the road that build the mystery, then check in game what had not been checked.

## Added
Six finds, read by walking up to them. `-journal` reads them again. The ending shows how many you found.

| Where | What it says |
|---|---|
| First lantern on the trail | The wick was cut |
| Graveyard by the first fight | The last keeper's grave is dug and empty |
| Broken stone at the crossroads | "While one keeper tends, the Sleeper does not wake" |
| Hidden cache | A keeper's journal: "Tamsin asks me to climb again tonight" |
| Before the hall | Another cut lantern, small bare footprints leading north |
| Past the gate | A sooty knife in a satchel stitched "Tamsin" |

Finding the satchel adds a closing line where your hero confronts Tamsin.

**Decided:** you kept Old Tamsin as the suspect.

## Fixed
- After the gate opened, the hall was the respawn point but its fight still restarted there, so a wipe could repeat.
  The gate opening now ends that fight.
- After a wipe your hero was no longer selected.

## Seen working in game
- Sylvanas as "Level 3 Scout"; Arrow Storm casts and goes on cooldown (I did not measure its damage).
- All six finds, the ending with and without the knife line's condition met (without: in an earlier version).
- The road crosses the stream at the ford; the camera follows and L frees it.
- The western waterfall reads as a cascade with mist, not a crisp vertical curtain.

## Not checked
- The northern waterfall: trees and the ledge hid it from the views I tried.
- That deep water blocks walking away from the ford.
- A full run on foot, how long it takes, balance, multiplayer. I jumped between places with test commands.

## Worth thinking about
- A lone level 3 Scout died twice to the glade's ghosts while I was jumping around, once standing in fog.
  Solo play may be harsh.
- Wherever the party wipes, the lantern ends up at the respawn point and must be picked up again.

Test chat: `-party`, `-go <place>`, `-clue 1` to `-clue 6`, `-gate`, `-win`, `-level`, `-foes`, `-tough`.
