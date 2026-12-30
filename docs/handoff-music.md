# Handoff: Suno music for The Last Lantern

## The job
Make original music in Suno for the situations below, for `projects/last-lantern`, a four-player co-op
Warcraft III adventure. Deliver the MP3 files. Wiring them into the map is a separate step (end of this file).

## The game
The Hollowmere valley is drowning in fog. Keepers once tended beacons that keep something called the Sleeper
asleep; the beacons have gone out. Players carry one lantern, relight the beacons, clear five dungeons and learn
that Old Tamsin, who sends them, put the lamps out after losing an apprentice, Lise, to the fog.
Tone: dark folk fantasy. Lonely, warm where there is light, never heroic bombast until the end.
Read `projects/last-lantern/notes/design.md` and `region-design.md` if you need more.

## Sound
- Instrumental only (turn Suno's vocals off; wordless choir is fine where listed).
- Acoustic and orchestral: low strings, hurdy-gurdy, nyckelharpa, frame drum, harp, solo cello, bells.
- A shared motif helps: a simple four-note "lantern" phrase. Make the main theme first, then use Suno's
  remix or cover of it for the village, the road and the finale.
- Do not name composers, games or bands in prompts.
- These loop under talking and combat sounds: steady level, no long silent intro, no big fade-out.

## Tracks, in priority order

| File | Where it plays | Length | Prompt to start from |
|---|---|---|---|
| `ll_theme.mp3` | Opening scene | 1-2 min | dark folk fantasy theme, solo nyckelharpa states a four-note motif, low strings join, lonely and hopeful, 70 bpm, instrumental |
| `ll_village.mp3` | Emberwatch, towns, inns | 2-3 min loop | warm village at night, fingerpicked lute and harp, soft cello, hearth comfort with unease underneath, 80 bpm, instrumental |
| `ll_road.mp3` | Exploring in fog | 2-3 min loop | sparse dark ambient folk, bowed drone, distant bell, hurdy-gurdy fragments, wary, no drums, instrumental |
| `ll_fight.mp3` | Ordinary fights | 1-2 min loop | driving frame drums, staccato low strings, tense folk skirmish, 120 bpm, instrumental |
| `ll_boss.mp3` | Dungeon and area bosses | 2-3 min loop | heavy war drums, grinding cello ostinato, wordless low choir, menacing, 130 bpm, instrumental |
| `ll_castle.mp3` | Emberfast siege | 2-3 min loop | besieged fortress, marching snare and horns, grim resolve, undead pressing the gate, 100 bpm, instrumental |
| `ll_dungeon.mp3` | Barrow Crypt, Undercroft | 2-3 min loop | deep underground, stone echo, slow pulse, dripping textures, low drone, dread, instrumental |
| `ll_vault.mp3` | Sunken Vault | 2-3 min loop | drowned cathedral, muffled bell, bowed vibraphone, watery reverb, mournful, instrumental |
| `ll_roots.mp3` | Hollow Roots | 2-3 min loop | child's lullaby on music box, slightly detuned, creaking strings, forest underground, eerie, instrumental |
| `ll_archive.mp3` | Keeper's Archive | 2-3 min loop | ancient library, solemn organ and harp, ticking pulse, reverent and cold, instrumental |
| `ll_sleeper.mp3` | The Sleeper | 3 min loop | colossal awakening, deep brass, choir without words, slow heartbeat drum, overwhelming, instrumental |
| `ll_dawn.mp3` | Ending | 1-2 min | the four-note motif fully resolved, sunrise, strings and harp, bittersweet relief, instrumental |

The first five give the most for the effort.

## Delivery
- MP3, 44.1 kHz stereo, 128 kbps, the exact names above, into `projects/last-lantern/music/`.
- Trim silence at both ends and check that each loop restarts without a jolt.
- Keep the total under about 40 MB; every player without the map downloads it from the host.
- Add `projects/last-lantern/music/README.md` with each track's Suno link, prompt and date.
- Check that the Suno plan used allows this use of the output before the map is shared.

## Wiring it in (for whoever integrates; not tried yet)
- `project.json` "files" can carry each track, e.g. `"war3mapImported\\ll_village.mp3": "music/ll_village.mp3"`.
  The build adds files the base map lacks; confirm it handles binary files of this size.
- Play with `PlayMusic` / `StopMusic`. Music may differ per player, so calls inside
  `if GetLocalPlayer() == p` are safe; change nothing else there.
- Hook points: `Cinema.play` (theme, dawn), `down()`/`up()` and `tickBoss` in `src/dungeons.lua`, boss and castle
  code in `src/region.lua` and `src/castle.lua`, safe/afflicted areas in `src/00-main.lua`.
- Start with one track and prove it plays in game with two players before adding the rest.
