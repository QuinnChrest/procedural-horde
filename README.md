# Procedural Horde

First-person, round-based zombie survival on a map that changes every day. Everyone gets the same map
on the same day, alone or with up to three friends. Two leaderboards: highest round and highest score, shared online through a small server.
Built with Godot 4.8.

- **Play:** open the folder in Godot and press F5.
- **Test:** `bash tools/run_tests.sh` runs every test file in parallel. Needs Node for the leaderboard server.
- **Test co-op:** `bash tools/test_coop.sh` runs two real copies playing together, both controlled by bots, with a leaderboard server.
- **Leaderboard server:** see [server/README.md](server/README.md). Set its address as `server_url` in `project.godot`; empty means scores stay on this PC.
- **Screenshots:** `godot --audio-driver Dummy --path . res://tools/screenshots.tscn` writes to `screenshots/`.

After adding a script with a new `class_name`, run `godot --headless --path . --import` once first.

## Layout

| Path | Role |
|---|---|
| `scripts/daily/` | Date to seed, the local leaderboards, and `online_board.gd` for the shared ones |
| `server/` | The leaderboard server (Node and SQLite) |
| `scripts/map/` | Seed to `MapLayout` (pure data), then to 3D nodes and zombie pathfinding |
| `scripts/rules/game_state.gd` | Rounds, points, buying, reviving, and the difficulty curve; no nodes or networking |
| `scripts/rules/shop.gd` | Weapon, perk and price tables |
| `scripts/game/game_match.gd` | Runs one attempt and carries messages between peers |
| `scripts/game/main.gd` | Menu, lobby, connection, and saving results |
| `scripts/actors/` | Player and zombie bodies |
| `scripts/audio/match_sounds.gd` | Turns events in a run into sound, on each peer |
| `sounds/` | The sound files |
| `tools/sounds/` | How the sound files were made from the original recordings |
| `scripts/dev/bot.gd` | Automatic player for tests |

## Daily map rules

- The day is UTC, and is fixed when a run starts. In co-op the host sends it.
- Map code may only use the generator's own `_rng`. Global random functions would give players different maps.
- Any change that alters maps must raise `MapGenerator.VERSION`. The golden test fails as a reminder.
- Only the map is fixed. Spawns and the Lucky Coffin are random on every attempt.
- Online, each player sends only their own run. Unsent runs are kept and retried.
- Practice runs and bots never reach the leaderboards.

## Multiplayer rules

The host owns `GameState` and the zombies. Peers send requests and movement input, and the host checks
them. Two exceptions keep play responsive: peers move their own body at once and are corrected by the
host, and shooters report which zombie they hit, which the host checks for plausibility.

Hosting uses UDP port 24817. Friends outside your network need that port forwarded, or a VPN.

## Sounds

The sounds are CC0 recordings; [ASSETS.md](ASSETS.md) says who made each. To change one, replace its file in
`sounds/` with a WAV of the same name and update ASSETS.md. Names ending in a number are takes of one sound, picked at random; `TAKES`
in `match_sounds.gd` says how many there are.

## More documents

- [docs/STATUS.md](docs/STATUS.md): what is tested, known gaps and suggested next steps
- [ASSETS.md](ASSETS.md): everything made by other people, with authors and licences
- [CLAUDE.md](CLAUDE.md): commands and rules for coding sessions
