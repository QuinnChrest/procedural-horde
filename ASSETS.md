# Assets made by other people

Everything in this project that was not made for it: who made it, where it came from, and on what terms.
Anything not listed here (code, maps, 3D shapes, menus, text) was written for this project with Claude.

**Keep this current.** Add a row in the same commit as any new outside asset. A test fails if a file in
`sounds/` is missing from the table below.

## In the game

### Sound recordings

All are from OpenGameArt and marked CC0 there: free for any use, credit not required. Downloaded 2026-12-28.
They were cut, levelled and layered, and some were slowed down.

| Pack | Made by | Download | Used for |
|---|---|---|---|
| [The Free Firearm Sound Library](https://opengameart.org/content/the-free-firearm-sound-library) | Ben Jaszczak, Brian Nelson, Kevin Heras, Matthew Nanney (submitted by bart) | `Prepared SFX Library.7z` | Gunshots |
| [Zombies Sound Pack](https://opengameart.org/content/zombies-sound-pack) | artisticdude | `zombies.zip` | Growls, deaths, one groan |
| [Zombie moans](https://opengameart.org/content/zombie-moans) | Darsycho (**"credit is appreciated"**) | `darsycho__zombie-moans.ogg` | Groans, one death, game over |
| [100 CC0 metal and wood SFX](https://opengameart.org/content/100-cc0-metal-and-wood-sfx) | rubberduck | `100-CC0-wood-metal-SFX.zip` | Boards, shop, Lucky Coffin, hit markers |
| [100 CC0 SFX](https://opengameart.org/content/100-cc0-sfx) | rubberduck | `100-CC0-SFX.zip` | Gongs, doors, empty gun, hit markers |
| [80 CC0 creature SFX](https://opengameart.org/content/80-cc0-creature-sfx) | rubberduck | `80-CC0-creature-SFX.zip` | Player hurt, downed, revived |
| [Handgun Reload Sound Effect](https://opengameart.org/content/handgun-reload-sound-effect) | zer0_sol | `reload.wav` | Reloading |
| [37 hits/punches](https://opengameart.org/content/37-hitspunches) | Independent.nu (submitted by qubodup) | `independent_nu_ljudbank-hits_and_punches.7z` | Hits, kills, player hurt |
| [Swishes Sound Pack](https://opengameart.org/content/swishes-sound-pack) | artisticdude | `swishes.zip` | Melee swing |

The game has no credits screen yet. Nothing here requires one, but it would be the place to thank these people.

### Engine

| What | Made by | Licence |
|---|---|---|
| [Godot 4.8](https://godotengine.org) | Juan Linietsky, Ariel Manzur and the Godot Engine contributors | MIT |
| Open Sans, the font of all text in the game (built into Godot) | The Open Sans Project Authors | SIL OFL 1.1 |

Godot itself contains other open-source work. If the game is ever given out as a built program, its licence
notices must go with it: see [Godot's guide](https://docs.godotengine.org/en/stable/about/complying_with_licenses.html).

## Only used for development

| What | Where | Made by | Licence |
|---|---|---|---|
| [GUT 9.7.1](https://github.com/bitwes/Gut), the test framework, with its icons | `addons/gut/` | Tom "Butch" Wesley | MIT, in `addons/gut/LICENSE.md` |
| Anonymous Pro font | `addons/gut/fonts/` | Mark Simonson | SIL OFL 1.1, in `OFL.txt` there |
| Courier Prime font | `addons/gut/fonts/` | Alan Dague-Greene, Quote-Unquote Apps | SIL OFL 1.1 |
| Lobster Two font | `addons/gut/fonts/` | Pablo Impallari | SIL OFL 1.1 |

The leaderboard server runs on [Node](https://nodejs.org) and uses no other packages.

## Which recordings are in each sound

The exact cuts are in [tools/sounds/build.js](tools/sounds/build.js).

| Sound | Made from |
|---|---|
| `board_break_1` | Metal and wood: wood_breaking_01; Metal and wood: wood_falling_01 |
| `board_break_2` | Metal and wood: wood_breaking_02; Metal and wood: wood_slam_02; Metal and wood: wood_falling_05 |
| `board_break_3` | Metal and wood: wood_cracking_03; Metal and wood: wood_hit_04; Metal and wood: wood_falling_06 |
| `board_nail_1` | Metal and wood: hammer_04; Metal and wood: wood_hammer_01 |
| `board_nail_2` | Metal and wood: hammer_02; Metal and wood: wood_hammer_02 |
| `box_ready` | 100 SFX: wooded_box_open; Metal and wood: metal_open_01 |
| `box_roll` | 100 SFX: door_01; Metal and wood: wood_hit_08; Metal and wood: wood_hit_05; Metal and wood: wood_hit_07 |
| `buy` | Metal and wood: keys_03; Metal and wood: metal_close_01 |
| `denied` | Metal and wood: wood_hit_09 |
| `door_open` | 100 SFX: door_02; 100 SFX: slam_03 |
| `downed` | Creature SFX: grunt_01; 100 SFX: slam_02 |
| `dry_fire` | 100 SFX: switch_01 |
| `game_over` | 100 SFX: gong_02; 100 SFX: gong_01; Zombie moans: zombie-moans_0 |
| `groan_1` | Zombie moans: zombie-moans_0 |
| `groan_2` | Zombie moans: zombie-moans_0 |
| `groan_3` | Zombie moans: zombie-moans_0 |
| `groan_4` | Zombie moans: zombie-moans_0 |
| `groan_5` | Zombie moans: zombie-moans_0 |
| `groan_6` | Zombies Pack: zombie-17 |
| `growl_1` | Zombies Pack: zombie-16 |
| `growl_2` | Zombies Pack: zombie-19 |
| `growl_3` | Zombies Pack: zombie-21 |
| `growl_4` | Zombies Pack: zombie-9 |
| `growl_5` | Zombies Pack: zombie-15 |
| `hit_1` | Hits/punches: hit15 |
| `hit_2` | Hits/punches: hit17 |
| `hit_3` | Hits/punches: hit14 |
| `hit_4` | Hits/punches: hit18 |
| `hurt_1` | Creature SFX: hurt_04; Hits/punches: hit26 |
| `hurt_2` | Creature SFX: hurt_05; Hits/punches: hit27 |
| `hurt_3` | Creature SFX: grunt_03; Hits/punches: hit29 |
| `kill_1` | Hits/punches: hit28 |
| `kill_2` | Hits/punches: hit30 |
| `kill_3` | Hits/punches: hit31 |
| `marker` | Metal and wood: hammer_04; 100 SFX: switch_01 |
| `marker_head` | Metal and wood: hammer_04; 100 SFX: switch_01; 100 SFX: bell_02 |
| `reload_end` | Handgun Reload: reload |
| `reload_start` | Handgun Reload: reload |
| `revived` | Creature SFX: breath; Metal and wood: wood_misc_07 |
| `round_end` | 100 SFX: gong_01 |
| `round_start` | 100 SFX: gong_01; 100 SFX: gong_02 |
| `shot_carbine` | Firearm Library: Marlin_336_I_17P |
| `shot_lmg` | Firearm Library: AK-47_C_31P |
| `shot_magnum` | Firearm Library: 1917_B_16P |
| `shot_pistol` | Firearm Library: 1911_A_34P; Firearm Library: Walther_PPQ_X_31P |
| `shot_rifle` | Firearm Library: AR-15_D_24P |
| `shot_scatter` | Firearm Library: Nova_O_17P; Firearm Library: Mossberg_N_26P |
| `shot_shotgun` | Firearm Library: Model_12_K_17P |
| `shot_smg` | Firearm Library: Carl_Gustav_M45_G_22P |
| `swap` | Metal and wood: tools_08 |
| `swing_1` | Swishes: swish-9; Swishes: swish-11 |
| `swing_2` | Swishes: swish-4; Swishes: swish-10 |
| `swing_3` | Swishes: swish-8; Swishes: swish-13 |
| `swing_4` | Swishes: swish-6; Swishes: swish-12 |
| `zombie_death_1` | Zombies Pack: zombie-2; Metal and wood: wood_slam_04 |
| `zombie_death_2` | Zombies Pack: zombie-22; Metal and wood: wood_slam_04 |
| `zombie_death_3` | Zombies Pack: zombie-8; Metal and wood: wood_slam_04 |
| `zombie_death_4` | Zombie moans: zombie-moans_0; Metal and wood: wood_slam_04 |
