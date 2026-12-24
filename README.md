# INDIA 2070 – INDIAN CITY DRIVING CHALLENGE

A 3D driving game set in a Hubballi-inspired city in 2070. The cars fly. The flyover is still under construction.

[![Play in your browser](docs/play.svg)](https://india-2070-driving-game.vercel.app)

**Play now: [india-2070-driving-game.vercel.app](https://india-2070-driving-game.vercel.app)** · **[Download for Windows](https://github.com/sagarganiger07-ctrl/india-2070-driving-game/releases/latest)** (better graphics)

[![Driving in the browser version. Click to play.](docs/browser.jpg)](https://india-2070-driving-game.vercel.app)

The Windows version:

![Flying over the unfinished flyover](docs/flying.jpg)

| Monsoon market | Sunset lanes | The flyover |
|---|---|---|
| ![Monsoon](docs/monsoon.jpg) | ![Sunset](docs/sunset.jpg) | ![Flyover](docs/flyover.jpg) |

## Play

**In the browser:** open [india-2070-driving-game.vercel.app](https://india-2070-driving-game.vercel.app) on a computer with a keyboard. Nothing to install. Tested in Chrome; Edge and Firefox should work but have not been tested yet.

**On Windows,** with better graphics, if your graphics card supports Vulkan:

1. Download `INDIA_2070.zip` from the [latest release](https://github.com/sagarganiger07-ctrl/india-2070-driving-game/releases/latest). It includes the Godot engine.
2. Right-click it and choose **Extract All**.
3. Double-click **PLAY INDIA 2070.bat**.

To run from the source code instead, download Godot 4.8 (standard, Windows 64-bit) from [godotengine.org](https://godotengine.org/download/archive/) and put `Godot_v4.8-stable_win64.exe` in a folder named `engine` inside this one.

The launcher looks for Godot 4.8 in `engine\` inside this folder, then in `..\tools\godot-4.8\`. The first launch prepares files for a few seconds.

To edit the game: open Godot, choose Import, select `project.godot`, then press F5.

## Controls

| Key | Car | Flying EV |
|---|---|---|
| W / S | Accelerate / brake, reverse | Forward / back |
| A / D | Steer | Slide left / right |
| Q / E | | Turn |
| SPACE | Handbrake | Climb |
| SHIFT | | Descend |
| F | | Take off / auto-land |
| B | | Boost |
| C / mouse | Change camera / look around | same |
| H, G, R | Headlights, horn, reset to road | same |
| TAB, ESC | Show controls, pause | same |

## Missions

1. **First Gear to Durgadbail**: residential lanes to the market
2. **Flyover Since 2031**: around the unfinished flyover
3. **Suspension Test**: potholes drain your suspension health
4. **Halli Express**: village and farm roads
5. **Namma Skyway**: fly the EV through sky rings and land on the Skyport
6. **Free Roam**: no timer, 15 hidden Dharwad pedhas, and a flyover gap you can jump

Scoring: checkpoint +150, dodge +10 to +50 (streak), near miss +25, pedha +100, moving a cow with the horn +30, gap jump +500. Pothole -10, crash -15 to -80, red light -50. Finishing gives +500 plus 10 per second left. The EV recharges on the green pads.

Settings: day, sunset, night or monsoon; three quality levels; volume; traffic amount; fullscreen or window.

## Folders

- `scenes/` menu, city, both vehicles, HUD, pause menu
- `scripts/world/` builds the whole city from code; `vehicles/`, `traffic/`, `gameplay/`, `ui/`, `core/`
- `shaders/`, `textures/`, `audio/` everything is original; `asset_tools/` has the Python scripts that generated the textures and sounds
- `tests/` automated play-tests: `bash tests/run_tests.sh`
- `web/` loading page, page for the Windows version and tools for the browser version

## Browser version

Needs the Godot 4.8 web export templates (`version.txt`, `web_nothreads_release.zip`, `web_nothreads_debug.zip`) in `../tools/godot-4.8/web_templates/`.

- `bash web/build.sh` builds `build/web`. Serve that folder with any web server, for example `python -m http.server`. The published build is on the `web-build` branch.
- `web/warm.js` compiles the graphics programs listed in `web/programs.json` side by side, which cuts the first load on Windows from over 90 seconds to about 12. After changing a shader, material or the Godot version the game still works, but loads slowly until the list is captured again (switching the 3D scale away from 1.0 also needs other programs): record each program's sources, attributes and draw calls in the browser, then run `web/pack_programs.py`.
- Signs and Kannada text come from images made by `asset_tools/bake_text.tscn`, because browsers cannot use the Windows fonts. Run it again after changing a sign.

## Known limitations

- Hubballi-inspired, not a street-accurate map. Shop names are invented.
- The city is about 0.7 x 0.5 km. Building interiors cannot be entered.
- Vehicles and people are modelled in code, so they look stylised up close.
- Damage is shown by score and suspension health, not by bent panels.
- Pedestrians step away from the car and cannot be hit.
- Keyboard and mouse only, so no phones.
- The browser version has simpler shadows, light and road reflections than the Windows version and draws small details only near the car. On laptops with two graphics chips, browsers often use the weak one: in Windows Settings > System > Display > Graphics, set the browser to High performance for about three times the speed.
- Kannada text uses a font already in Windows (Nirmala UI). On a PC without a Kannada font it may show as boxes.

Cost: Rs 0. Made with Godot Engine (MIT licence, godotengine.org).
