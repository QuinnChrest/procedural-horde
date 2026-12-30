# Working on Procedural Horde

A first-person, round-based zombies game in Godot 4.8 (GDScript). The map is generated once per day and is
the same for everyone. Solo or co-op for up to four, with leaderboards for highest round and highest score.
Other maps can be played by seed, for fun only.

Read [README.md](README.md) for the layout and the map and multiplayer rules, [docs/STATUS.md](docs/STATUS.md)
for what is tested, known gaps and what to do next, and [ASSETS.md](ASSETS.md) before adding outside work.

## Commands

Run from Git Bash. Godot was installed with winget and is not on PATH:

    godot=$(find "$LOCALAPPDATA/Microsoft/WinGet/Packages" -maxdepth 2 -iname 'godot*console*.exe' | head -1)

- Play: `"$godot" --path .`
- All tests, in parallel (about a minute): `bash tools/run_tests.sh`
- Co-op between two real copies (about 45 seconds): `bash tools/test_coop.sh`
- One test file: `"$godot" --headless --path . -s res://addons/gut/gut_cmdln.gd -gconfig= -gtest=res://tests/test_rules.gd -gexit`
- Look at the guns: `"$godot" --path . -- --range` to walk among them, the zombies and a mirror, or run `tools/gun_shots.tscn` for screenshots
- Look at the rooms: run `tools/room_shots.tscn -- kitchen barn` for screenshots of kinds of room, or name a theme or plot
- Look at reloads, strikes and crouching, moment by moment: run `tools/motion_shots.tscn -- rifle dry` (or `kept`, `strike`, `crouch`)
- Look at the title screen: run `tools/menu_shots.tscn` for screenshots in front of every plot, or add `-- silo 3`
- Look at the characters: run `tools/figure_shots.tscn` for screenshots
- After adding a `class_name` or a sound: `"$godot" --headless --path . --import`
- Try a gun on zombies: `"$godot" --path . -- --seed=3 --gun=goodbye`
- Build for Windows and Mac: `bash tools/build.sh`. Raise `config/version` in `project.godot` for each release; only the same version can play together
- Co-op between two built copies: `GAME=build/windows/ProceduralHorde.exe bash tools/test_coop.sh`
- Start without the menu: options are listed above `_dev_options` in `scripts/game/main.gd`

Run both test scripts before committing a change to the game. Look at `tools/screenshots.tscn` output after
changing anything visible.

After a pull request is merged, update `main` and delete the local branch. Merges are squashed, so git needs
`git branch -D`; first check that `git diff <branch> <merge commit>` is empty.

## Rules that are easy to break

- **Maps:** map code draws random numbers only from the generator's `_rng` (a `MapRng`). The look of a map uses `_hash`. Any change that alters maps must
  raise `MapGenerator.VERSION` and update `GOLDEN` in `tests/test_map.gd`. That also starts new leaderboards.
- **Rules live in `GameState`,** with no nodes or networking, so tests can drive them. Only the host calls its
  rule methods; other peers use `apply_*`. Both emit the same signals.
- **Never trust a peer.** The host checks every request, shot and swing.
- **Sound adds no network messages.** `MatchSounds` works from signals every peer already gets, and has its
  own random generator, never `state.rng`.
- **Tests never touch the player's real files.** Point `Settings.path` and the leaderboard at test files.
  Bots and custom runs never reach the leaderboards.

## Decisions already made

- Solo difficulty was playtested on 2026-12-28, on indoor maps and then on a farm, and felt right. Don't retune it unasked.
- Sounds and music must be real recordings, not synthesized, even as placeholders.
- Outside assets: prefer CC0, ask before downloading, and add them to ASSETS.md in the same commit.
- The leaderboard server is built but not hosted, by choice. `server_url` stays empty until that changes.
