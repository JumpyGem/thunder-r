# How the code works

Made with Godot 4.5.1. About 20,000 lines of GDScript in `scripts/` and about 100 test and picture scripts in `tests/`. Almost every model is built by code.

- **Who builds what:** `kit.gd` (basic shapes, furniture), `gunsmith.gd` and `newguns.gd` (guns, arms), `carsmith.gd` and `roadsmith.gd` (cars, bikes, lorries), `milsmith.gd`, `jetsmith.gd` and `helismith.gd` (military vehicles, jets, helicopters), `person.gd`, `buildings.gd`, `basekit.gd`, `scenery.gd`, `terrain.gd`.
- **Named parts matter.** `vehicle.gd` moves parts by name: `w0` to `w5` wheels, `turret`, `barrel`, `rotor`, `tail`, `gear`, `flame`, `canopy`, `mid`, `seat0`, `seat1`, `sw`, `glass`, `m0` onwards missiles, `p0` to `p3` propellers, `k0` onwards tank track wheels, `bar_r` and `bar_b` siren lights. New models need the same parts in the right places.
- **Directions and size:** metres, forward is -Z, up is +Y. Gun barrels point to -Z. Line new guns up with the sight height in `gunsmith.gd`.
- **Realistic guns and arms:** `realguns.gd` uses the models in `assets/guns`, with the magazine, slide and lamp as separate pieces. `art/blender/guns.py` makes seven of them from the asset pack, `art/blender/arsenal.py` models the M249, SCAR-H, P90, M82, Desert Eagle and sword, and `art/arms_out.gd` cuts the arms out of the soldier. `gunsmith.gd` still makes the loose rounds and silencers.
- **Realistic aircraft:** `art/blender/jets.py` models every aircraft and the four cockpits (`blender -b --factory-startup -P art/blender/jets.py -- "Fighter jet" out.glb`, or `pit_jet`, `pit_attack`, `pit_cabin`, `pit_cargo`). `realair.gd` puts them in place of the blocky bodies and `shaders/aircraft.gdshader` paints them. `cockpit.gd` draws the working screens and dials and moves the pilot's arms; its tables of screen and dial positions must match the ones in `jets.py`. Pictures: `tests/air.gd` (outside), `tests/pitview.gd` (from the seat), `tests/airshow.gd` (in the real world).
- **Realistic cars:** `realcar.gd` lists them with their seat positions, dirt and trim colours; `shaders/car.gdshader` draws them. `art/blender/ridgeback.py` models the off-roader. `art/blender/cars.py` makes the other 16 from the outlines in `carsmith.gd` (shaping tools in `coach.py`, lamps, grilles and wheels in `styles.py`): `blender -b -P cars.py -- "Hopper" out.glb`. Run at most two at once, or the graphics card runs out of memory. Size, hitbox and handling still come from `carsmith.gd` and `data.gd`. `tests/carshow.gd` takes pictures.
- **Realistic soldiers:** `art/people_out.gd` splits the asset pack's soldiers into kit pieces in `assets/people` and gives them elbows and wrists. `soldier.gd` puts the pieces, body type and height together on a skeleton, and `person.gd` still decides the poses. `tests/peopleview.gd` and `tests/herosoldier.gd` take pictures.
- **Realistic world:** `look.gd` holds the materials and the Low, Medium and High settings. `scenery.gd` runs the sky, `terrain.gd` the land and trees, and `grass.gd` the grass near the player. The shaders are in `shaders/`. `art/blender/trees.py` models the plants and `art/world_assets.gd` shrinks the ground and wall textures. `tests/world.gd` takes pictures of any place, and `tests/speed.gd` measures frames a second.
- **Countryside:** `W.raw()` is the shape the roads are planned on, so it must never change; `W.land()` smooths it for walking and drawing, and `W.wood()` says how deep in a wood a place is. `terrain.gd` scatters the plants. Near you they are full models, shown a 42.7 m patch at a time; `card.gdshader` leaves those same patches out of the flat far-away trees, so the patch size must match in both. Beyond 512 m pieces, one `GROVE` stands for a handful of trees. The mountains are painted in `sky.gdshader`, and the cloud shadows in `clouds.gdshaderinc` must use whole-number noise, or neighbouring meshes disagree.
- **Faces and hair:** `art/blender/heads.py` turns the scanned heads into game heads, `art/blender/hair.py` grows the hairstyles, and `art/heads_out.gd` packs both. `face.gd` builds a head; the face sliders are worked out in `shaders/face.gdshaderinc`.
- **Hands:** `art/blender/hands.py` bends the CC0 hand into five shapes (relaxed, fist, trigger, hold, flat) and `art/hands_out.gd` packs them. `hands.gd` turns a hand round a grip, wheel or bar and keeps the wrist in line; `person.gd` picks the shape. `tests/handview.gd` takes close-ups.
- **Looks and gear:** `looks.gd` holds every choice, the looks people get if nobody has chosen, and how much damage each piece of gear stops. `Looks.clean` checks looks that arrive from other computers, so add new choices there too. `wardrobe.gd` is the character editor. A player's own look is kept in their settings file and sent to the host as the action `look`. Tests: `tests/looks.gd`, and `tests/wardrobe.gd` for pictures.
- **Hitboxes** are separate from looks. Tyres touch the ground, and people fit the seats.
- **The host is in charge** of the world (`game.gd`, `main.gd`), and friends send requests to it.
- **Saves:** changing what is stored needs a new save version that still opens older saves.

## Running it

- `godot --headless --import` after adding files. Twice when there is a new `class_name`.
- `./run.sh 100 --headless --fixed-fps 60 -s tests/play.gd` runs a test. Look for `FAILS: 0`. `LINES_MAX=300` shows more. Some tests need settings: see the top of the file.
- Good ones after changing models: `check_guns`, `check_world`, `check_buildings`, `cars_all`, `drive`, `drift`, `look`, `simple`, `chopper`, `play`, and `duo_host` with `duo_client`.

## Releasing

Every push to `main` builds the game, tries it on Windows and releases it to players. Work on a branch and open a pull request: that gets the same build and try-out, without a release.
The launcher's picture and icon are drawn by `tools/launcher_art`: `godot --path tools/launcher_art -s go.gd`, then copy `back.jpg` to `launcher/` and `icon_new.png` to `launcher/winres/icon.png`.

## Join codes
`scripts/codes.gd` lets a friend join with a six-letter code. `online/worker.js` is the small Cloudflare service that introduces the two PCs; no game traffic passes through it. Each friend's normal ENet traffic is carried over a WebRTC data channel and handed to the game's own port on the host's PC, so joining by address works in the same world.
- Test the service: `node online/test.mjs`. Run it on this PC only: `node online/local.mjs 8787`, then set `THUNDER_CODES=http://127.0.0.1:8787` for `tests/codes.gd`. Scripts started with `-s` never use the live service unless told to.
- Put a change online: `npx wrangler@4 deploy` in `online`. The relay for homes that cannot connect directly needs two secrets, `TURN_KEY_ID` and `TURN_KEY_API_TOKEN`; without them it is simply not offered. Never put them in the repository.
- The add-on's DLL ships next to `ThunderR.exe`; `launcher/release.py` adds it to every release.
