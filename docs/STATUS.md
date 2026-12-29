# Status and next steps

Last updated 2026-12-28. Update this when something is finished, tested or decided.

## Working

- Daily map from the UTC date, plus custom maps by seed, alone or in co-op
- Farm theme, the first map theme: four palettes, three kinds of field
- Rounds, eight weapons, three perks, wall guns, ammo locker, the Lucky Coffin, doors, boards, melee
- A model for each gun, with moving parts, recoil and muzzle flash, and a gun range to try them in, with a mirror and every zombie outfit
- Low-poly clothed characters: six zombie outfits, four ways of walking, a wind-up and swing, a colour for each player, and hands that hold and reload every gun
- Downing and reviving; co-op for up to four over the network
- Local leaderboards, and an online server that is ready to host
- Recorded sound for every event, with a volume slider in the settings
- A hit marker sound when you hit a zombie, with a ring for headshots
- Settings in the menu and pause screen: volume, field of view, mouse sensitivity, inverting each mouse axis, an FPS counter, and the shape, colour and size of the crosshair
- Ultrawide screens show more at the sides, with the menu and HUD kept towards the middle

## How far each part has been tested

| Part | Tested by |
|---|---|
| Solo play, difficulty | A person: felt about right, on the first indoor maps and again on a farm |
| Sounds | A person listened while playing: good, after the melee swing was replaced |
| Hit marker sounds | Automatic tests, and measured against the gunshots. **Not** yet judged by a person |
| Map generation | Automatic checks on 2,000 maps |
| Farm look | Screenshots only |
| Seeds | Automatic tests |
| Gun models and gun range | Automatic tests and screenshots. **Not** yet judged by a person |
| Character models, hands, zombie walks and swings | Automatic tests and screenshots, and a person in the gun range: looking good. Co-op view **not** yet judged by a person |
| Co-op | Two copies on one PC, played by bots. **Not** two PCs, the internet, or people |
| Co-op difficulty | Nobody yet |
| Settings and ultrawide | Automatic tests, and screenshots at 16:9, 21:9 and 32:9. **Not** yet judged by a person |
| Leaderboard server | Automatic tests on one PC. **Never** hosted; the Railway steps are untested |

## Known gaps

- No music, and no farm sounds
- Every map is a farm until there is a second theme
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

1. **Play co-op on two PCs.** It is the largest untested part, and shows whether its difficulty is right.
2. **Make an exported Windows build,** so friends can play without installing Godot. Leave out `addons/gut`
   and include the licence notices described in ASSETS.md.
3. **Host the leaderboard server,** following [server/README.md](../server/README.md). Until then boards are per PC.
4. **Music,** as CC0 recordings.
5. **Easier joining,** such as invite codes, so hosts need not forward a port.

## Where to change things

| To change | Look in |
|---|---|
| Weapons, perks, prices | `scripts/rules/shop.gd` |
| How guns look, sit in view, kick and move | `scripts/weapons/gun_designs.gd` |
| Zombie count, health, speed, spawn rate | The curve functions near the top of `scripts/rules/game_state.gd` |
| Points | The `POINTS_` constants in `scripts/rules/game_state.gd` |
| Farm size, rooms, names, furniture | `scripts/map/themes/farm_plan.gd` (raise `VERSION`) |
| Doors, windows, shops on maps | `scripts/map/map_generator.gd` (raise `VERSION`) |
| Colours, lighting, how the farm looks | `scripts/map/themes/farm_look.gd`. Changing `LOOKS` alters maps |
| How zombies and players behave | `scripts/actors/zombie.gd`, `player.gd` |
| Bodies, clothes, colours | `scripts/actors/outfits.gd` |
| How characters stand, walk and swing | `scripts/actors/figure.gd` |
| Where hands hold each gun | `grip`, `support` and `fetch` in `scripts/weapons/gun_designs.gd` |
| Settings, and what they start at | `scripts/game/view_settings.gd`, `scripts/ui/settings_list.gd` |
| How the crosshair is drawn, and what it starts as | `scripts/ui/crosshair.gd` |
| Which sound plays when, and how loud | `scripts/audio/match_sounds.gd` |
| How a sound is made | [tools/sounds/README.md](../tools/sounds/README.md) |
