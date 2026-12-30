# Procedural Horde

First-person, round-based zombie survival on a map that changes every day. Everyone gets the same map
on the same day, alone or with up to three friends. Any other map can be played just for fun, by seed. Two leaderboards: highest round and highest score, shared online through a small server.
Built with Godot 4.8.

- **Download:** builds for Windows and Mac are on the [releases page](https://github.com/QuinnChrest/procedural-horde/releases).
- **Play from the source:** open the folder in Godot and press F5.
- **Build:** `bash tools/build.sh` makes both zips in `build/`. It needs Godot's export templates, from Editor > Manage Export Templates.
- **Test:** `bash tools/run_tests.sh` runs every test file in parallel. Needs Node for the leaderboard server.
- **Test co-op:** `bash tools/test_coop.sh` runs two real copies playing together, both controlled by bots, with a leaderboard server.
- **Leaderboard server:** see [server/README.md](server/README.md). Set its address as `server_url` in `project.godot`; empty means scores stay on this PC.
- **Gun range:** the "Gun range" button in the menu, or `godot --path . -- --range`. Every gun to pick up and shoot, with no rounds. A mirror shows you as teammates see you, and there are harmless zombies in every outfit, one of each walk and one short of an arm, to look at.
- **Screenshots of the guns:** `godot --audio-driver Dummy --path . res://tools/gun_shots.tscn` writes to `screenshots/`. Add `-- sheets`, `hands`, `map` or names of guns, such as `goose`, for only those.
- **Reloads and strikes, moment by moment:** `godot --audio-driver Dummy --path . res://tools/motion_shots.tscn` writes a sheet for each gun to `screenshots/`. Add `-- dry`, `kept`, `strike`, `crouch` or names of guns for only those.
- **Screenshots of the characters:** `godot --audio-driver Dummy --path . res://tools/figure_shots.tscn` writes to `screenshots/`. Add `-- zombies`, `players`, `hands`, `running`, `game`, `range` or `split` for only those.
- **Screenshots:** `godot --audio-driver Dummy --path . res://tools/screenshots.tscn` writes to `screenshots/`. Add `-- hospital`, `station` or `farm` for every room of one theme, or the name of a plot, such as `silo`, `courtyard` or `plane`, for one of its floor plans. The window stays out of sight.
- **Screenshots of the menu:** `godot --audio-driver Dummy --path . res://tools/menu_shots.tscn` shows the title screen in front of every plot. Add `-- screens` for the lobby, credits, pause and results, `-- silo 3` for three maps of one plot, or `-- wide` for a 21:9 screen.
- **Screenshots of the rooms:** `godot --audio-driver Dummy --path . res://tools/room_shots.tscn -- kitchen barn` shows each kind of room on six maps, without the gun or HUD. Name a theme or plot instead for every room of one map and views from outside, and add a number to skip that many maps.

After adding a script with a new `class_name`, run `godot --headless --path . --import` once first.

## Playing with friends

One person hosts, and up to three join by typing an address from the host's lobby. Everyone needs the same version.

- **On one network:** use the address marked "On your network".
- **Over the internet:** everyone joins the same VPN, such as Tailscale, and uses the address marked "Through a VPN". Or the host
  forwards UDP port 24817 on their router and gives friends their public address.

## Layout

| Path | Role |
|---|---|
| `scripts/daily/` | Date or typed text to seed, the local leaderboards, and `online_board.gd` for the shared ones |
| `server/` | The leaderboard server (Node and SQLite) |
| `scripts/map/` | Seed to `MapLayout` (pure data), then to 3D nodes and zombie pathfinding |
| `scripts/map/themes/` | For each map theme: a floor plan, a look, and `_furniture.gd` with its furniture and small things |
| `scripts/rules/game_state.gd` | Rounds, points, buying, reviving, and the difficulty curve; no nodes or networking |
| `scripts/rules/shop.gd` | Weapon, perk and price tables |
| `scripts/game/game_match.gd` | Runs one attempt and carries messages between peers |
| `scripts/game/main.gd` | Menu, lobby, connection, and saving results |
| `scripts/ui/` | The menu, HUD, pause and results. `menu.gd` has the title screen and its pages, `menu_style.gd` their colours and lettering, and `menu_backdrop.gd` today's map behind them |
| `scripts/actors/` | Players and zombies. `outfits.gd` has the shapes of bodies and clothes, `figure.gd` how they stand and walk, `arms.gd` how arms reach and hold guns |
| `scripts/weapons/` | The gun models: `gun_designs.gd` has the handling of all and the shapes of the first eight, `more_gun_designs.gd` the other shapes, `gun_finish.gd` their materials |
| `scripts/dev/gun_range.gd` | The gun range, a hand-made place outside the map generator. `mirror.gd` is its mirror |
| `scripts/audio/match_sounds.gd` | Turns events in a run into sound, on each peer |
| `sounds/` | The sound files |
| `tools/sounds/` | How the sound files were made from the original recordings |
| `scripts/dev/bot.gd` | Automatic player for tests |

## Daily map rules

- The day is UTC, and is fixed when a run starts. In co-op the host sends it.
- Map code may only use the generator's own `_rng`. Global random functions would give players different maps.
- Any change that alters maps must raise `MapGenerator.VERSION`. The golden test fails as a reminder.
- Only the map is fixed, with the guns it sells and those its Lucky Coffin holds. Spawns and what the coffin gives you are random on every attempt.
- Online, each player sends only their own run. Unsent runs are kept and retried.
- Custom runs and bots never reach the leaderboards.

## Custom maps and seeds

Every map comes from a seed, a number up to 4294967295. The menu shows today's; the pause and results screens
show the one being played. To play another, choose "Custom map" in the menu or the co-op lobby and enter a
seed. Leave it empty for a random map. Words work too, and always give the same map.

- Custom runs never count for the leaderboards, even on today's seed. Only "Today's map" does.
- A seed gives the same map only while `MapGenerator.VERSION` stays the same.

To choose what you get, pick a type beside the seed box. The game then plays the next seed of that type, counting up
from yours, and shows that one, so a friend who types it in gets the same map. Today's map cannot be chosen.

## Map themes

Each seed picks one of three themes, all equally likely:

- **Farm:** a fenced yard, with a farmhouse, a barn and a stable or coop around it. There are three kinds, or plots:
  a great barn to run through from the yard to a paddock, a silo in the middle of the yard, or a maze cut through the corn.
- **Hospital:** wards and corridors behind an ambulance bay, where parking spaces are painted around the parked ambulance. The plots are a courtyard with corridors in a ring round
  it, an open ward cut into lanes by curtains, or a collapsed corridor with a way round through the rooms behind.
- **Station:** a polar research station. Two huts joined by a tunnel, with a landing pad and a generator. The plots are
  a crashed plane to run through, a radar dome to circle, or containers stacked into a maze.

Open areas are rooms without a building, so the rules, doors, windows and pathfinding treat them the same.

Rooms need not be rectangles. `rooms` has the main part of each and `annexes` the rest. A plan can also stand inner
walls, low rails and tall hedges inside a room (in `edges`), and big set pieces (in `props`). The generator keeps
doors, windows and goods clear of them. `map_plan.gd` has the shared pieces, such as lanes and double doors.

`furnisher.gd` furnishes the rooms last, from the `SETS` in each plan. For every kind of room these say:

- `must`: what stands along the walls in every such room, such as a stove, counter and sink. Each has shorter versions for small rooms. A map without space for them is drawn again.
- `may`: more for the walls, until about 30% of an indoor floor is taken.
- `middle`: at most one centrepiece, with a way round it.
- `loose`: single pieces that need no wall.

Furniture never stands in front of doors, windows, goods or stairs, always has free floor in front, and makes no dead ends.
A piece is `[kind, cells wide, cells deep]`. Zombies must be able to reach a player beside any of it (`test_furniture.gd`).

Small things, such as rugs, pictures, plates and spilled papers, come from `dress()` in the theme's furniture. They block
nothing, so they must lie flat, hang close to a wall or overhead, or be on something solid. Use `_hash` or `roll` for them, never the map's `_rng`.

Each theme has three plots, listed in its plan as `PLOTS`. To add one, write another `_draw_` function there, add its
name, and say what it promises in `_plot_problems` in `test_map.gd`.

To add a theme:

1. Write a plan that extends `MapPlan`, like `hospital_plan.gd`: the rooms, their kinds, and the `SETS` of furniture in them. Draw only from the `MapRng` it is given.
2. Write a look that extends `MapLook`, like `hospital_look.gd`: palettes, walls, roofs, scenery, and what each floor sounds like (`footing`). `EdgeFog` hides everything more than about 13 metres beyond the rooms, so build scenery only close by. Never draw a window on a wall: `pane_at` decides where there is glass, and `_lower_pane` and `_pane_chance` say what it looks like, so that every window goes through its wall into a room. Draw its furniture and small things in a file that extends `Furniture`. Only props may block the way, and must fit their cells.
3. Add its name to `MapGenerator.THEMES`, and a case where the plan and the look are made (`map_generator.gd`, `map_builder.gd`).
4. Say where its upper floor goes, in `storey()` in the plan.
5. Add its buildings, open area and look to the checks in `test_map.gd`.
6. Raise `MapGenerator.VERSION` and update `GOLDEN`.

Keep floor area, windows and door prices close to the other themes, since the difficulty was judged on farms.

## Upper floors

Every map has one: over the farmhouse, along the back of the hospital's main block, or over the station's science hut.
It is always two rooms with a free opening between them, and each has its own flight of stairs behind a door to buy, so
there are two ways out. Zombies climb the stairs like anyone else, and break in through one or two boarded windows up there,
so nobody can hold out by watching the stairs. Something outside leads up to each: a felled tree, a fire escape or a
snowdrift. The other windows up there have glass in them, and are only for looking out.

- A cell upstairs is the cell below it plus `MapLayout.UP`, on the same grid. Rooms, edges, doors, goods and pathfinding
  therefore need no special cases. Only `cell_at`, `floor_at` and the other functions between cells and points know about height.
- A flight is `FLIGHT` cells between walls. They belong to the room above, as does the hole over them.
- Nothing falls or steps up. Bodies are put at `MapLayout.floor_at` every tick, on the host and on other peers alike.
  Floors and stairs stop bullets, sight and the use key (`Layers.FLOORS`), but not bodies.
- A plan says where the floor goes in `storey()`. `MapGenerator` adds the rooms and finds places for the stairs.
- A window upstairs that zombies use has its `outside` cell on a ledge, and a `ramp`: the ground cells under the way up.
  `Zombie` walks up from `RAMP_FOOT` to `RAMP_TOP`, one `RAMP_GAP` behind another. Where it stands says all, so the climb
  needs no messages. Each look draws its own `way_up`, which must follow `slope_at`.
- Anything that compares places by `x` and `z` alone must check the height too, or it will reach through the floor.

## Multiplayer rules

The host owns `GameState` and the zombies. Peers send requests and movement input, and the host checks
them. Two exceptions keep play responsive: peers move their own body at once and are corrected by the
host, and shooters report which zombie they hit, which the host checks for plausibility.

Hosting uses UDP port 24817. Friends outside your network need that port forwarded, or a VPN.

## Guns

There are 24 guns, but each map has only some of them, drawn from its seed. Its walls sell one from each list in
`Shop.WALL_GUNS`: a cheap one by the spawn, then dearer ones as rooms get deeper. Its Lucky Coffin holds the last three of
those and three from `Shop.COFFIN_GUNS`, which are never on a wall. Everyone starts with the Sidearm.

Each gun is drawn in code from outlines and turned profiles, in `gun_designs.gd` and `more_gun_designs.gd`. `HANDLING` in the first sets how it is
held, how hard it kicks and which parts move. None of that changes how a gun plays; its damage, spread and
other numbers are in `shop.gd`. The same model appears in your hands, in a teammate's, on walls and over the
Lucky Coffin.

To add a gun: a row in `Shop.WEAPONS`, its id in `WALL_GUNS` or `COFFIN_GUNS` (which alters maps, so raise `MapGenerator.VERSION`), a row in
`HANDLING` in the same order (which also says where both hands go), a function that draws it, and a `shot_` sound. Instead of a sound of its
own, a gun can borrow another's recording with `shot` and `pitch`, as 16 do. The gun range and the tests pick it up from there. The range button is left out of exported release builds.

## Characters

Zombies and players are low-poly figures drawn in code, with flat facets and separate stiff pieces that bend at
the joints. Clothes are real shapes, not just colours. Each zombie's outfit comes from its id, so every peer sees
the same one, and each player has their own jacket and cap colour, on teammates and on your own sleeves.

- To add a zombie outfit, add a row to `Outfits.ZOMBIES`.
- Zombies walk in one of five ways: `Figure.GAITS` has a steady walker, a shambler, one that drags a lame leg behind
  it, a lurcher and one that staggers. Quick ones break into a run. The zombie's id picks, and it changes nothing
  about speed or damage.
- Two zombies in seven have lost an arm (`Outfits.lost_arm`, also from the id), whatever they wear and however they
  walk. They strike with the other one, just as hard.
- However a zombie leans, its hips give way to keep its head in place (`Figure.NECK_ROOM`).
- Walking follows how far a figure really moves, so it needs no network messages. A zombie's swing is sent along
  with its position, and lands at `Zombie.WINDUP`, when the host deals the damage.
- Zombies dig themselves out of the ground where they spawn (`Figure.rise`, `burrow.gd`), for `Zombie.RISE_TIME`.
  They can be shot meanwhile. `Zombie.place` puts one straight on its feet, which tests rely on.
- A killing headshot opens the head down the middle (`Figure.split_head`). The halves are cut from the same shapes as the
  whole head (`BodyShaper.half`), so any new head splits too. The host says so when it announces the death.
- They climb through an open window one at a time. Between `FRAME_FROM` and `FRAME_TO` nothing may turn or push
  them, or they would catch on the posts. The climb (`Figure.CLIMB`) is posed from where the zombie is, not from
  a clock, so it needs no network messages and changes no speeds.
- Hands are shaped so the forearm comes from where a real one would, and the tests fail if any wrist bends further
  than about 45 degrees forwards or back, or 40 sideways, on any gun, while firing
  or at any point in a reload.
- A zombie's head must stay above `Zombie.HEAD_HEIGHT` and inside its capsule in every pose, or shots at it
  would miss or not count as headshots. While it climbs or digs, the capsule leans with the body instead.
  `test_figures.gd` and `test_windows.gd` check this, and that hands stay on every gun.

## Running

Nobody can shoot while running, which is only ever forwards. The gun goes down, and takes `GameState.LOWER_TIME` to
come back up; a click meanwhile is kept until it has. Reloading and melee still work. Each peer checks this
before it shoots, and the host checks it again in `try_fire`, with some tolerance because shots and movement can
arrive out of step. Whether a teammate is running is sent along with their position.

Your gun and view sway as you walk, and more as you run (`SWAY` and `HEAD_SWAY` in `player.gd`), in time with the
footsteps. The view never turns away from where you aim, so shots still land on the crosshair.

Ctrl or C crouches, and pressed again stands you back up. Crouching lowers your eyes by `Figure.CROUCH_DROP` and slows you to `Player.CROUCHED`. You can
shoot, reload and strike while crouched, but not run. It has no effect on zombies.

## Reloads, bullets and melee

`gun_motion.gd` says what happens when in a reload or a blow, and `gun_model.gd` moves the gun, its parts and the hands to
match, the same way in your own view, a teammate's and the mirror. A reload depends on the kind of gun (`reload.kind` in
`HANDLING`) and on whether it was fired until empty: an empty magazine drops to the floor and the bolt is worked afterwards,
while a part-full one is taken out by hand and kept. Shells go in one at a time, revolvers take a speedloader, and
double barrels break open. It always fits the time the rules give the reload, so faster reloads only look faster.

High calibers go through several zombies: `pierce` in `shop.gd` says how many, from 2 for the Old Soldier to 5 for the
Long Goodbye, and each one takes a quarter of what is left of the damage (`GameMatch.PIERCED`). Walls stop every bullet. The
host cuts a shot down to what its gun can do, and counts each zombie once.

Guns with a stock hit with the butt, and pistols are swung in one hand. The host tells the others when somebody strikes.
Both are only for show: reach, damage and timing are in `game_state.gd` and `game_match.gd`.

## Controls

Players can change every key and mouse button in the settings, with two for each action; Escape always opens the menu.
`controls.gd` holds the actions, what they start with and what is saved. Text that names a key must ask `Controls.title`
for it. To add an action, give it a row in both `TITLES` and `DEFAULTS`.

## Sounds

The sounds are CC0 recordings; [ASSETS.md](ASSETS.md) says who made each. To change one, replace its file in
`sounds/` with a WAV of the same name and update ASSETS.md. Names ending in a number are takes of one sound, picked at random; `TAKES`
in `match_sounds.gd` says how many there are.

Footsteps follow how far each body really moves, so they need no network messages. What they sound like comes
from the floor: dirt, grass, straw, snow, wood, tile, concrete or metal. Each theme's look says which in
`footing`. Steps have their own few voices, so a horde's feet never cut off a growl.

## Surfaces and light

`patterns.gd` draws every surface in code. For each point it gives a shade, a height and a roughness, which become
the colour, the bumps and the shine. To add one, add it to `TILE` and `BUMPS` and draw it in `_row`.

Each indoor room has soft light coloured by its own lamps (`_fill_room` in `map_look.gd`), kept as bright as the
light outdoors so that no corner hides a zombie. Lamp faces are brighter than white, and only those glow.

## More documents

- [docs/STATUS.md](docs/STATUS.md): what is tested, known gaps and suggested next steps
- [ASSETS.md](ASSETS.md): everything made by other people, with authors and licences
- [CLAUDE.md](CLAUDE.md): commands and rules for coding sessions
