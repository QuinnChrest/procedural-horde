# Rebuilding the sounds

The files in `sounds/` are finished, so this is only for changing how one is made. The original downloads
are not in the repository (about 200 MB); [ASSETS.md](../../ASSETS.md) links to each.

1. Download and unpack the packs into one folder outside the repository, using these folder names.
   The recipes depend on them.

   | Folder | Pack | A file should be at |
   |---|---|---|
   | `x1` | Free Firearm Sound Library | `x1/Prepared SFX Library/1911/…` |
   | `x2` | Zombies Sound Pack | `x2/zombies/zombie-1.wav` |
   | `x3` | Zombie moans | `x3/darsycho__zombie-moans_0.ogg` (rename if needed) |
   | `x5` | 100 CC0 metal and wood SFX | `x5/hammer_01.ogg` |
   | `x6` | 100 CC0 SFX | `x6/gong_01.ogg` |
   | `x7` | Handgun Reload | `x7/reload.wav` |
   | `x8` | 37 hits/punches | `x8/hits/hit01.mp3.flac` |
   | `x9` | 80 CC0 creature SFX | `x9/breath.ogg` |
   | `x10` | Swishes Sound Pack | `x10/swishes/swish-1.wav` |
   | `x11` | Different steps | `x11/gravel.ogg` |
   | `x12` | Fantozzi's Footsteps | `x12/Fantozzi-footsteps/flac/Fantozzi-SandL1.flac` (delete the `ogg` folder) |
   | `x13` | 42 Snow and Gravel Footsteps | `x13/Corsica_S-Walking_in_Snow/…` |

2. Decode them. A browser does this, so nothing needs installing. Create an empty output folder, run
   `node tools/sounds/decode.js <packs folder> <decoded folder>`, open `http://127.0.0.1:24950`, and run
   `go()` in the browser console. `go('hammer')` decodes only matching names. Then stop the script.
3. Edit a recipe in `build.js`, then run `node tools/sounds/build.js <decoded folder> <output folder>`.
   Add part of a name, such as `step_`, to make only those sounds. Then only their packs are needed
   (for steps: `x5`, `x11`, `x12` and `x13`).
4. Copy the files you meant to change into `sounds/`, run `godot --headless --path . --import`, update
   ASSETS.md, and run the tests.

On 2026-12-28 `build.js` reproduced every file in `sounds/` exactly (the footsteps were added later that day). Decoding in a different browser version
may shift samples slightly.
