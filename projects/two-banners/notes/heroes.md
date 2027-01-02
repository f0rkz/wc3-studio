# Hero models

The stock hero models that can be picked for a Two Banners class, as photographed in game on
2027-01-02. 87 showed a model. The pictures are Blizzard's art, so they are not in the repository.
`builds/` is ignored by git; the contact sheets were made in `builds/heroes/`, one per group below.

## Changing a class's model

1. Put the code in that class's row in `kits.js`, and in `units.noHeroAbilities` in `project.json`.
2. Run `node projects/two-banners/kits.js`, then build.
3. Check the casting animations in game: a model may lack a motion or play two of them the same way.
4. Check its speed. Jaina walks at 270, so `SPEED` in `kits.js` gives her the Archmage's 320.

## Alliance (25)

| Code | Name | Unit | Notes |
| --- | --- | --- | --- |
| `Haah` | Kelen the Seeker | High Elf Archmage | mounted |
| `Hamg` | Archmage (standard) | Archmage | mounted |
| `Hant` | Antonidas | Archmage | mounted |
| `Hapm` | Admiral Proudmoore | Paladin |  |
| `Harf` | Arthas | Paladin |  |
| `Hart` | Arthas | Paladin |  |
| `Hblm` | Blood Mage (standard) | Blood Mage |  |
| `Hddt` | Thalorien Dawnseeker | Master Swordsman |  |
| `Hdgo` | Dagren the Orcslayer | Paladin |  |
| `Hgam` | Antonidas | Ghostly Archmage | mounted |
| `Hhkl` | Halahk the Lifebringer | Paladin |  |
| `Hjai` | Jaina | Archmage | **our Mage** |
| `Hjnd` | Jennalla Deemspring | Ranger |  |
| `Hkal` | Kael | Blood Mage |  |
| `Hlgr` | Lord Garithos | Dark Knight | mounted |
| `Hmbr` | Muradin Bronzebeard | Mountain King |  |
| `Hmgd` | Magroth the Defender | Paladin |  |
| `Hmkg` | Mountain King (standard) | Mountain King | **our Warrior** |
| `Hpal` | Paladin (standard) | Paladin | **our Paladin** |
| `Hpb1` | Lord Nicholas Buzan | Paladin |  |
| `Hpb2` | Sir Gregory Edmunson | Paladin |  |
| `Hssa` | Anasterian Sunstrider | High King |  |
| `Huth` | Uther | Paladin |  |
| `Hvsh` | Lady Vashj | Sea Witch |  |
| `Hvwd` | Sylvanas Windrunner | Ranger | **our Ranger** |

## Horde (13)

| Code | Name | Unit | Notes |
| --- | --- | --- | --- |
| `Obla` | Blademaster (standard) | Blademaster | **our Blademaster** |
| `Ocb2` | Cairne Bloodhoof | Tauren Chieftain |  |
| `Odrt` | Drek'Thar | Far Seer | mounted |
| `Ofar` | Far Seer (standard) | Far Seer | mounted |
| `Ogld` | Gul'dan | Warlock | **our Warlock** |
| `Ogrh` | Grommash Hellscream | Blademaster |  |
| `Opgh` | Grommash Hellscream | Blademaster |  |
| `Orex` | Rexxar | Beastmaster |  |
| `Orkn` | Rokhan | Shadow Hunter |  |
| `Osam` | Samuro | Blademaster |  |
| `Oshd` | Shadow Hunter (standard) | Shadow Hunter | **our Shadow Hunter** |
| `Otch` | Tauren Chieftain (standard) | Tauren Chieftain | **our Warrior** |
| `Othr` | Thrall | Far Seer | mounted |

## Night elf (13)

| Code | Name | Unit | Notes |
| --- | --- | --- | --- |
| `Ecen` | Cenarius | Demigod |  |
| `Edem` | Demon Hunter (standard) | Demon Hunter |  |
| `Edmm` | Terrorblade | Demon Hunter |  |
| `Eevi` | Illidan | Demon Hunter |  |
| `Eevm` | Illidan | Demon Hunter |  |
| `Efur` | Malfurion | Keeper of the Grove | mounted |
| `Ekee` | Keeper of the Grove (standard) | Keeper of the Grove |  |
| `Ekgg` | Ghost | Keeper of the Grove |  |
| `Emfr` | Malfurion | Keeper of the Grove | mounted |
| `Emoo` | Priestess of the Moon (standard) | Priestess of the Moon | mounted |
| `Etyr` | Tyrande | Priestess of the Moon | mounted |
| `Ewar` | Warden (standard) | Warden |  |
| `Ewrd` | Maiev | Warden |  |

## Undead (15)

| Code | Name | Unit | Notes |
| --- | --- | --- | --- |
| `Uanb` | Anub'arak | Crypt Lord |  |
| `Ubal` | Balnazzar | Dreadlord |  |
| `Uclc` | Kel'Thuzad | Lich |  |
| `Ucrl` | Crypt Lord (standard) | Crypt Lord |  |
| `Udre` | Dreadlord (standard) | Dreadlord |  |
| `Udth` | Detheroc | Dreadlord |  |
| `Uktl` | Kel'Thuzad | Lich |  |
| `Ulic` | Lich (standard) | Lich |  |
| `Umal` | Mal'Ganis | Dreadlord |  |
| `Usyl` | Sylvanas | Dark Ranger |  |
| `Utic` | Tichondrius | Dreadlord |  |
| `Uvar` | Varimathras | Dreadlord |  |
| `Uvng` | Dalvengyr | Dreadlord |  |
| `Uwar` | Archimonde | Warlock |  |
| `Udea` | Death Knight (standard) | Death Knight | mounted |

## Neutral (21)

| Code | Name | Unit | Notes |
| --- | --- | --- | --- |
| `Naka` | Akama | Elder Sage |  |
| `Nal2` | Alchemist | Alchemist |  |
| `Nal3` | Alchemist | Alchemist |  |
| `Nalc` | Alchemist (standard) | Alchemist |  |
| `Nalm` | Alchemist | Alchemist |  |
| `Nbbc` | Blademaster | Blademaster |  |
| `Nbrn` | Dark Ranger (standard) | Dark Ranger |  |
| `Nbst` | Beastmaster (standard) | Beastmaster |  |
| `Nfir` | Firelord (standard) | Firelord |  |
| `Nkjx` | Kil'jaeden | Warlock | huge |
| `Nmag` | Magtheridon | Pit Lord |  |
| `Nman` | Mannoroth | Pit Lord |  |
| `Nmsr` | Murloc Sorcerer | Murloc Sorcerer |  |
| `Nngs` | Sea Witch (standard) | Sea Witch |  |
| `Npal` | Forsaken Paladin | Forsaken Paladin |  |
| `Npbm` | Brewmaster (standard) | Brewmaster |  |
| `Npld` | Magtheridon | Pit Lord |  |
| `Nplh` | Pit Lord (standard) | Pit Lord |  |
| `Nrob` | Tinker (standard) | Tinker |  |
| `Nsjs` | Chen Stormstout | Brewmaster |  |
| `Nswt` | Sea Witch | Sea Witch |  |

## Showed nothing (16)

These codes made a hero unit with nothing on screen, so do not pick them without checking:

`Hct1` Garek, `Hctl` Landen, `Hjsm` Ilastar, `Hleo` Leonid, `Uany` Anya, `Uarf` Arthas, `Ubru` Baron Rivendare, `Ubtr` Baron Rivendare, `Uctl` Landen, `Ugr2` Garek, `Ugr3` Garek, `Ugrk` Garek, `Ujsm` Ilastar, `Uput` Putress, `Uzkf` Sir Zeliek, `Nglx` Glix Xizzix.
