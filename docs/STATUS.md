# Status and next steps

Last updated 2026-12-30. Update this when something is finished, tested or decided.

## Working

- Daily map from the UTC date, plus custom maps by seed, alone or in co-op
- Three map themes, each with four palettes: farm, hospital and polar station. Custom maps can be of a chosen type
- Three kinds of farm, with L-shaped rooms, stalls, hedges and double doors: a great barn, a silo yard and a corn maze
- Three kinds of hospital (courtyard, open ward, collapsed corridor) and of station (crashed plane, radar dome, containers)
- Rooms furnished for what they are, as if left in a hurry: furniture along the walls, at most one centrepiece, and small things on walls, floors and tables. Yards, bays and outside walls are dressed too
- An upper floor on every map, with two flights of stairs: farmhouse bedrooms, a hospital ward, or the top of the science hut. Zombies come in through one or two boarded windows up there, by a storm-felled tree, a fire escape or a snowdrift. Every other window, on both floors, is real glass between a room and the outside
- Thick fog round the edge of every map, in the colour of its sky, in place of distant scenery
- Rounds, 24 weapons of which each map has its own few, three perks, wall guns, ammo locker, the Lucky Coffin, doors, boards, melee
- A model for each gun, with moving parts, recoil and muzzle flash, and a gun range to try them in, with a mirror and every zombie outfit
- Low-poly clothed characters: six zombie outfits, five ways of walking (one drags a leg), some with an arm missing, a wind-up and swing, a colour for each player, and hands that hold and reload every gun
- Reloads that suit each gun and whether it is empty, butt strokes and pistol whips, all of which teammates see too
- High-caliber guns that shoot through several zombies, and heads that split open on a killing headshot
- Crouching, switched on and off with Ctrl or C
- Running puts the gun down, so nobody can shoot until they slow to a walk. Your gun and view sway when walking, and more when running
- Zombies dig themselves out of the ground, in earth, snow or tarmac, and climb over window sills one at a time
- Downing and reviving; co-op for up to four over the network
- Local leaderboards, and an online server that is ready to host
- Footsteps for players and zombies that change with the floor: dirt, grass, straw, snow, wood, tile, concrete and metal
- Surfaces with grain, bumps, shine, stains and wear, and rooms lit in the colour of their own lamps
- Recorded sound for every event, with a volume slider in the settings
- A hit marker sound when you hit a zombie, with a ring for headshots
- Settings in the menu and pause screen: every key and mouse button except Esc, volume, fullscreen or window, field of view, mouse sensitivity, inverting each mouse axis, an FPS counter, and the shape, colour and size of the crosshair
- Ultrawide screens show more at the sides, with the menu and HUD kept towards the middle

## How far each part has been tested

| Part | Tested by |
|---|---|
| Solo play, difficulty | A person: felt about right, on the first indoor maps and again on a farm, before farms were redrawn |
| Sounds | A person listened while playing: good, after the melee swing was replaced |
| Hit marker sounds | Automatic tests, and measured against the gunshots. **Not** yet judged by a person |
| Footsteps | Automatic tests, and a person while playing: good, after the tile and metal steps were replaced |
| Surfaces and lighting | Screenshots of every theme, and a frame takes the GPU about half as long again (0.9 to 1.3 ms on an RTX 5070 Ti). A person played with them and it seemed good. **Not** tried on a slower PC |
| Map generation | Automatic checks on 2,000 maps |
| The three kinds of farm | Automatic tests, including zombies chasing into every room, and screenshots. Floor area, windows and door prices are close to the old farms'. A person played them on 2026-12-28: they played well. Difficulty was not judged separately |
| The three hospitals and three stations | Automatic tests, including zombies chasing into every room, bots and screenshots. Floor area, windows and door prices are close to the farms', but a courtyard has more doors to buy. A person played a hospital on 2026-12-28 and found the ambulance far too small and the parking lines senseless; both have been redone since. **Not** otherwise judged by a person |
| Upper floors and stairs | Automatic tests: 2,000 maps, zombies chasing into every room upstairs, walking, shooting and co-op across floors. Screenshots of all nine plots. They add 15 to 30% more floor, and two or three doors. Played by a person on 2026-12-29: "It felt good". Which themes were played was not noted |
| Windows upstairs, and the ways up to them (2026-12-30) | Added because a person who played saw that upstairs could be held by opening one flight only. Automatic tests: 2,000 maps, and a crowd up every way in on one map of each plot. Screenshots of all nine plots. Farmhouses that face the yard often have room for one window only. A person played it with plain ladders, and wanted a reason for zombies to get in there, so the tree, fire escape and snowdrift replaced them. Those are **not** yet played by a person |
| Fog at the edge, and windows to look through (2026-12-30) | A person saw that windows outside had none inside, so false windows are gone, and so is the hospital's top storey, which had no rooms. An automatic test looks through every window on three maps of each plot. Screenshots of all nine plots. Windows take the GPU at most about 0.05 ms, and the fog the GPU about 0.05 ms more, at 1920x1080 (RTX 5070 Ti). **Not** yet judged by a person |
| Furnished rooms and exteriors (2026-12-30) | Automatic tests: 2,000 maps for what each room needs, free floor in front, no dead ends and no more than 42% of a room filled; two maps of each plot for spots zombies cannot reach, and 15 more of each once by hand; zombies chasing into every room. Screenshots of all nine plots. Indoor floors are 20 to 29% full on average, but small wards, pharmacies, theatres, laboratories and bunk rooms reach 36 to 40%. Zombies now walk to the player's side of furniture that stands free. A frame takes the GPU about 5% longer and the CPU 0.03 to 0.5 ms longer than before (RTX 5070 Ti), with about 1.6 times the draw calls; the maze went from 745 to 2,139. A person played it on 2026-12-30: "I like how this feels". Whether fuller rooms are harder is **not** yet judged: there are about 58 pieces on a map where there were 10 |
| Seeds | Automatic tests |
| Gun models and gun range | Automatic tests and screenshots. **Not** yet judged by a person |
| The 16 guns added after the first eight, and drawing guns per map | Automatic tests and screenshots. Their damage was set close to the first eight by arithmetic. **Not** yet played or judged by a person, nor their borrowed sounds |
| Character models, hands and zombie swings | Automatic tests and screenshots, and a person in the gun range: looking good. Co-op view **not** yet judged by a person |
| Zombie walks redrawn on 2026-12-28, the leg-dragger and missing arms | Automatic tests and screenshots, and a person in the gun range on 2026-12-28: good |
| No shooting while running, the lowered gun, and sway | Automatic tests, also between two peers, and a person in the gun range on 2026-12-28: good. Whether it makes the game harder is **not** yet judged |
| Reloads, melee and crouching (2026-12-30) | Automatic tests: hands and wrists on all 24 guns through every reload and strike, and crouching and strikes seen between two peers. Screenshots, moment by moment. A person tried them in the gun range on 2026-12-30: "looks good" |
| Shooting through zombies, and heads splitting (2026-12-30) | Automatic tests, also between two peers, and screenshots. It makes seven guns stronger against crowds and earn more points. A person tried a run with the Long Goodbye on 2026-12-30: "lgtm". The balance of the others is **not** yet judged, and splitting has no sound of its own |
| Changing the controls | Automatic tests and screenshots. **Not** yet tried by a person |
| Zombies digging out and climbing in | Automatic tests, and screenshots of all three themes. Digging out delays each zombie by 1.4 seconds; climbing takes as long as before. **Not** yet judged by a person |
| Co-op | Two copies on one PC, played by bots. **Not** two PCs, the internet, or people |
| Co-op difficulty | Nobody yet |
| Lobby with characters, pause, results and credits (2026-12-30) | Automatic tests and screenshots. **Not** yet judged by a person |
| Title screen in front of today's map (2026-12-30) | Automatic tests, and screenshots of three maps of each plot and at 21:9. **Not** yet judged by a person |
| Fullscreen and borderless window | Automatic tests that the choice is kept. **Not** yet tried on a real screen |
| Settings and ultrawide | Automatic tests, and screenshots at 16:9, 21:9 and 32:9. **Not** yet judged by a person |
| Leaderboard server | Automatic tests on one PC. **Never** hosted; the Railway steps are untested |

## Known gaps

- 16 guns borrow the shots of the first eight, at another pitch
- No music, and no sounds that belong to a theme, such as wind or a humming light
- Zombies wear the same six outfits on every theme
- Everything is made of simple shapes and textures drawn in code
- Zombies have one way of dying, and no reaction to being hit
- Friends cannot join a run in progress
- Playing over the internet needs the host to forward UDP port 24817, or a VPN
- The leaderboard server trusts the scores it is sent, so a determined player can fake one
- The builds are not signed by a paid developer account, so Windows and macOS warn before the first start
- The Mac build has never been run: there was no Mac to try it on
- Stereo sound cannot tell front from behind; close zombies growl more often to make up for it

## Suggested next steps

Suggestions, not decisions. Roughly in order of value:

1. **Play upstairs into later rounds,** to judge whether the windows there stop anyone from holding out, without making it too hard.
2. **Play a small ward, theatre or bunk room in later rounds,** to judge whether the fullest rooms are too tight.
3. **Play each hospital and station,** to judge how they look and whether they are as hard as a farm.
4. **Play co-op on two PCs.** It is the largest untested part, and shows whether its difficulty is right.
5. **Try the Mac build** on a real Mac, with Apple silicon if possible.
6. **Host the leaderboard server,** following [server/README.md](../server/README.md). Until then boards are per PC.
7. **Music,** as CC0 recordings.
8. **Easier joining,** such as invite codes, so hosts need not forward a port.

## Where to change things

| To change | Look in |
|---|---|
| Weapons, perks, prices | `scripts/rules/shop.gd` |
| Which guns a map can have | `WALL_GUNS` and `COFFIN_GUNS` in `scripts/rules/shop.gd` (raise `VERSION`) |
| How guns look, sit in view, kick and move | `scripts/weapons/gun_designs.gd`, `more_gun_designs.gd` |
| Zombie count, health, speed, spawn rate | The curve functions near the top of `scripts/rules/game_state.gd` |
| How many zombies a bullet goes through | `pierce` in `scripts/rules/shop.gd` |
| Points | The `POINTS_` constants in `scripts/rules/game_state.gd` |
| Size, rooms and names of a theme, and which furniture its rooms get | Its plan, such as `scripts/map/themes/farm_plan.gd` (raise `VERSION`) |
| How rooms are furnished | `scripts/map/furnisher.gd` (raise `VERSION`) |
| How furniture and small things look | `scripts/map/themes/farm_furniture.gd` and so on; shared shapes in `scripts/map/furniture.gd` |
| Where the upper floor goes | `storey()` in each theme's plan; its stairs are in `scripts/map/map_generator.gd` (raise `VERSION`) |
| Doors, windows, shops on maps | `scripts/map/map_generator.gd` (raise `VERSION`) |
| Colours, lighting, how a theme looks | Its look, such as `scripts/map/themes/farm_look.gd`. Changing `LOOKS` alters maps |
| What all themes share | `scripts/map/map_plan.gd`, `scripts/map/map_look.gd` |
| How zombies and players behave | `scripts/actors/zombie.gd`, `player.gd` |
| Bodies, clothes, colours | `scripts/actors/outfits.gd` |
| How characters stand, walk, swing, climb and dig themselves out | `scripts/actors/figure.gd` |
| When things happen in a reload or a strike | `scripts/weapons/gun_motion.gd` |
| Where hands hold each gun | `grip`, `support`, `fetch`, `swing` and `rack` in `scripts/weapons/gun_designs.gd` |
| How the menu looks | `scripts/ui/menu_style.gd`; the camera and zombies behind it are in `scripts/ui/menu_backdrop.gd` |
| Settings, and what they start at | `scripts/game/view_settings.gd`, `scripts/ui/settings_list.gd` |
| Actions, and the keys they start with | `scripts/game/controls.gd` |
| How the crosshair is drawn, and what it starts as | `scripts/ui/crosshair.gd` |
| How surfaces are drawn | `scripts/map/patterns.gd` |
| What each floor sounds like | `footing` in each theme's look |
| Which sound plays when, and how loud | `scripts/audio/match_sounds.gd` |
| How a sound is made | [tools/sounds/README.md](../tools/sounds/README.md) |
