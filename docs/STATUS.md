# Status and next steps

Last updated 2026-12-29. Update this when something is finished, tested or decided.

## Working

- Daily map from the UTC date, plus custom maps by seed, alone or in co-op
- Three map themes, each with four palettes: farm, hospital and polar station. Custom maps can be of a chosen type
- Three kinds of farm, with L-shaped rooms, stalls, hedges and double doors: a great barn, a silo yard and a corn maze
- Three kinds of hospital (courtyard, open ward, collapsed corridor) and of station (crashed plane, radar dome, containers)
- An upper floor on every map, with two flights of stairs: farmhouse bedrooms, a hospital ward, or the top of the science hut
- Rounds, 24 weapons of which each map has its own few, three perks, wall guns, ammo locker, the Lucky Coffin, doors, boards, melee
- A model for each gun, with moving parts, recoil and muzzle flash, and a gun range to try them in, with a mirror and every zombie outfit
- Low-poly clothed characters: six zombie outfits, five ways of walking (one drags a leg), some with an arm missing, a wind-up and swing, a colour for each player, and hands that hold and reload every gun
- Running puts the gun down, so nobody can shoot until they slow to a walk. Your gun and view sway when walking, and more when running
- Zombies dig themselves out of the ground, in earth, snow or tarmac, and climb over window sills one at a time
- Downing and reviving; co-op for up to four over the network
- Local leaderboards, and an online server that is ready to host
- Footsteps for players and zombies that change with the floor: dirt, grass, straw, snow, wood, tile, concrete and metal
- Surfaces with grain, bumps, shine, stains and wear, and rooms lit in the colour of their own lamps
- Recorded sound for every event, with a volume slider in the settings
- A hit marker sound when you hit a zombie, with a ring for headshots
- Settings in the menu and pause screen: every key and mouse button except Esc, volume, field of view, mouse sensitivity, inverting each mouse axis, an FPS counter, and the shape, colour and size of the crosshair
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
| Upper floors and stairs | Automatic tests: 2,000 maps, zombies chasing into every room upstairs, walking, shooting and co-op across floors. Screenshots of all nine plots. They add 15 to 30% more floor, two or three doors and no windows. Played by a person on 2026-12-29: "It felt good". Which themes were played was not noted, nor whether narrow stairs make upstairs too good a place to hold out |
| Seeds | Automatic tests |
| Gun models and gun range | Automatic tests and screenshots. **Not** yet judged by a person |
| The 16 guns added after the first eight, and drawing guns per map | Automatic tests and screenshots. Their damage was set close to the first eight by arithmetic. **Not** yet played or judged by a person, nor their borrowed sounds |
| Character models, hands and zombie swings | Automatic tests and screenshots, and a person in the gun range: looking good. Co-op view **not** yet judged by a person |
| Zombie walks redrawn on 2026-12-28, the leg-dragger and missing arms | Automatic tests and screenshots, and a person in the gun range on 2026-12-28: good |
| No shooting while running, the lowered gun, and sway | Automatic tests, also between two peers, and a person in the gun range on 2026-12-28: good. Whether it makes the game harder is **not** yet judged |
| Changing the controls | Automatic tests and screenshots. **Not** yet tried by a person |
| Zombies digging out and climbing in | Automatic tests, and screenshots of all three themes. Digging out delays each zombie by 1.4 seconds; climbing takes as long as before. **Not** yet judged by a person |
| Co-op | Two copies on one PC, played by bots. **Not** two PCs, the internet, or people |
| Co-op difficulty | Nobody yet |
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
- No fullscreen setting; the window can only be maximised
- No credits screen, and no exported build that friends could run without Godot
- Stereo sound cannot tell front from behind; close zombies growl more often to make up for it

## Suggested next steps

Suggestions, not decisions. Roughly in order of value:

1. **Play upstairs on every theme and into later rounds,** to judge whether holding the stairs makes rounds too easy.
2. **Play each hospital and station,** to judge how they look and whether they are as hard as a farm.
3. **Play co-op on two PCs.** It is the largest untested part, and shows whether its difficulty is right.
4. **Make an exported Windows build,** so friends can play without installing Godot. Leave out `addons/gut`
   and include the licence notices described in ASSETS.md.
5. **Host the leaderboard server,** following [server/README.md](../server/README.md). Until then boards are per PC.
6. **Music,** as CC0 recordings.
7. **Easier joining,** such as invite codes, so hosts need not forward a port.

## Where to change things

| To change | Look in |
|---|---|
| Weapons, perks, prices | `scripts/rules/shop.gd` |
| Which guns a map can have | `WALL_GUNS` and `COFFIN_GUNS` in `scripts/rules/shop.gd` (raise `VERSION`) |
| How guns look, sit in view, kick and move | `scripts/weapons/gun_designs.gd`, `more_gun_designs.gd` |
| Zombie count, health, speed, spawn rate | The curve functions near the top of `scripts/rules/game_state.gd` |
| Points | The `POINTS_` constants in `scripts/rules/game_state.gd` |
| Size, rooms, names and furniture of a theme | Its plan, such as `scripts/map/themes/farm_plan.gd` (raise `VERSION`) |
| Where the upper floor goes | `storey()` in each theme's plan; its stairs are in `scripts/map/map_generator.gd` (raise `VERSION`) |
| Doors, windows, shops on maps | `scripts/map/map_generator.gd` (raise `VERSION`) |
| Colours, lighting, how a theme looks | Its look, such as `scripts/map/themes/farm_look.gd`. Changing `LOOKS` alters maps |
| What all themes share | `scripts/map/map_plan.gd`, `scripts/map/map_look.gd` |
| How zombies and players behave | `scripts/actors/zombie.gd`, `player.gd` |
| Bodies, clothes, colours | `scripts/actors/outfits.gd` |
| How characters stand, walk, swing, climb and dig themselves out | `scripts/actors/figure.gd` |
| Where hands hold each gun | `grip`, `support` and `fetch` in `scripts/weapons/gun_designs.gd` |
| Settings, and what they start at | `scripts/game/view_settings.gd`, `scripts/ui/settings_list.gd` |
| Actions, and the keys they start with | `scripts/game/controls.gd` |
| How the crosshair is drawn, and what it starts as | `scripts/ui/crosshair.gd` |
| How surfaces are drawn | `scripts/map/patterns.gd` |
| What each floor sounds like | `footing` in each theme's look |
| Which sound plays when, and how loud | `scripts/audio/match_sounds.gd` |
| How a sound is made | [tools/sounds/README.md](../tools/sounds/README.md) |
