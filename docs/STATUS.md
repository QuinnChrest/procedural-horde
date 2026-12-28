# Status and next steps

Last updated 2026-12-28. Update this when something is finished, tested or decided.

## Working

- Daily map from the UTC date, plus practice maps
- Rounds, eight weapons, three perks, wall guns, ammo locker, the Lucky Coffin, doors, boards, melee
- Downing and reviving; co-op for up to four over the network
- Local leaderboards, and an online server that is ready to host
- Recorded sound for every event, with a volume slider in the menu and pause screen

## How far each part has been tested

| Part | Tested by |
|---|---|
| Solo play, difficulty | A person: felt about right |
| Sounds | A person listened while playing: good, after the melee swing was replaced |
| Map generation | Automatic checks on 2,000 maps |
| Co-op | Two copies on one PC, played by bots. **Not** two PCs, the internet, or people |
| Co-op difficulty | Nobody yet |
| Leaderboard server | Automatic tests on one PC. **Never** hosted; the Railway steps are untested |

## Known gaps

- No music
- Everything is made of plain boxes: no models, textures or animation
- Friends cannot join a run in progress
- Playing over the internet needs the host to forward UDP port 24817, or a VPN
- The leaderboard server trusts the scores it is sent, so a determined player can fake one
- No credits screen, and no exported build that friends could run without Godot
- Stereo sound cannot tell front from behind; close zombies growl more often to make up for it

## Suggested next steps

Suggestions, not decisions. Roughly in order of value:

1. **Play co-op on two PCs.** It is the largest untested part, and shows whether its difficulty is right.
2. **Make an exported Windows build,** so friends can play without installing Godot. Leave out `addons/gut`
   and include the licence notices described in ASSETS.md.
3. **Host the leaderboard server,** following [server/README.md](../server/README.md). Until then boards are per PC.
4. **Real art,** starting with the zombie and the guns, which are on screen most.
5. **Music,** as CC0 recordings.
6. **Easier joining,** such as invite codes, so hosts need not forward a port.

## Where to change things

| To change | Look in |
|---|---|
| Weapons, perks, prices | `scripts/rules/shop.gd` |
| Zombie count, health, speed, spawn rate | The curve functions near the top of `scripts/rules/game_state.gd` |
| Points | The `POINTS_` constants in `scripts/rules/game_state.gd` |
| Map size, rooms, names | `scripts/map/map_generator.gd` (raise `VERSION`) |
| Colours, lighting, how things look | `scripts/map/map_builder.gd`, `scripts/actors/`. Changing the number of `THEMES` alters maps |
| Which sound plays when, and how loud | `scripts/audio/match_sounds.gd` |
| How a sound is made | [tools/sounds/README.md](../tools/sounds/README.md) |
