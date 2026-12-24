# Hill Game

[![test](https://github.com/saifcs50-cs50/hill-game/actions/workflows/test.yml/badge.svg)](https://github.com/saifcs50-cs50/hill-game/actions/workflows/test.yml)

A 2D hill-climb game for Android that looks like pen doodles in a school notebook. It is made with
[Godot](https://godotengine.org) 4.7 and GDScript, and plays offline.

[Play it in your browser](https://saifcs50-cs50.github.io/hill-game/) with the arrow keys. The first load is about 40 MB.

![The home screen: a red hatchback on a hill, drawn in blue pen on graph paper](docs/img/home.png)

You drive over hills that keep coming, pick up coins and fuel, earn extra coins for flips and long jumps, and spend
them on vehicles, stages and upgrades. It is a prototype that I'm building towards a Play Store release, and "Hill
Game" is a working title. There are no ads, no in-app purchases and no network code. Coins only come from driving, and
every price is fixed.

| | |
|---|---|
| ![A hatchback in the air over the Meadow stage](docs/img/jump.png) | ![A supercar on the Moon stage, drawn in chalk on black paper](docs/img/moon.png) |
| ![The garage with vehicle stats and upgrades](docs/img/garage.png) | ![The four stages, each on a different kind of paper](docs/img/stages.png) |

The screenshots come from a web export of the game at 1280 x 720.

## Driving

Hold the right half of the screen for gas and the left half for brake and reverse. On a computer, use the Right and
Left arrows or click either half of the window. In the air, the same inputs rotate the vehicle. Android Back, Escape or
the button in the top right corner pauses a run, and quitting from there keeps the coins you collected.

If the car lands on its head, the driver (a crash-test dummy) is thrown out and the crash plays in slow motion.

### How the suspension works

Each wheel is its own rigid body on a groove joint, so it can only slide up and down against the chassis. A spring and
damper written in GDScript push the wheel and the body apart on every physics step (`_apply_suspension` in
[`game/scripts/vehicle.gd`](game/scripts/vehicle.gd)). Godot's built-in 2D physics runs at 120 Hz with interpolation,
and each vehicle has its own spring, drive and grip numbers in `game/scripts/vehicles/`.

The first demo felt too planted when I played it, as if the car was stuck to the hill. I retuned it with gravity at
820 px/s² on the normal stages (100 px is one metre), softer and longer suspension, more power, some bounce in the
tyres and extra kickers in the terrain.

## Vehicles and stages

| Vehicle | Price in coins | Character |
|---|---|---|
| Hatchback | free | Light, cheap, flips easily |
| 4x4 Pickup | 2,500 | All-wheel drive and a long wheelbase |
| Monster Truck | 8,000 | Huge wheels and soft springs |
| Supercar | 15,000 | Fast on smooth ground, bad on bumps |

| Stage | Price in coins | Drawn on | What changes |
|---|---|---|---|
| Meadow | free | graph paper | Rolling hills that get steeper |
| Desert | 1,500 | a yellow legal pad | Long dunes, big jumps, scarce fuel |
| Arctic | 5,000 | plain paper, blue pen | Icy slopes with little grip |
| Moon | 12,000 | black paper, chalk | Low gravity, craters and ramps |

Each vehicle has four upgrades (engine, suspension, tyres, fuel tank) with ten levels each. Terrain is generated from a
seed in chunks around the car and freed behind it. Flips and long jumps pay coins, with a combo multiplier for tricks landed
back to back. Progress is saved to `user://save.cfg`, and a damaged save is set aside instead of crashing the game.

## The notebook look

The art is painted in greys and bright colours, then one shader
([`game/shaders/pen.gdshader`](game/shaders/pen.gdshader)) redraws it: an outline where the brightness jumps, hatching
for the greys, felt-tip for the colours, and the paper underneath. On black paper the pen becomes chalk. Text sits on a
layer above the shader so it stays sharp. The lines wobble as if they are being redrawn, and "Wobbly pen lines" in
Settings stops that. The project uses Godot's GL Compatibility renderer, the one meant for low-end devices and the web.

## Sound

`game/scripts/audio/` synthesises a four-layer engine sound that follows wheel speed, the effects (coins, fuel,
landings, crash, tricks, buttons) and percussion-only music with one groove per stage. Music is off until you switch it
on in Settings.

## Run it

You need Godot 4.7, the standard build (not .NET). Open `game/project.godot` in the editor and press play, or:

```bash
godot --path game
```

To watch a bot drive (debug builds only):

```bash
godot --path game res://main.tscn -- --autodrive
```

Import, tests and the audio check, the same command CI runs:

```bash
./build.sh test
```

A web export, which needs the Godot 4.7 web export templates:

```bash
mkdir -p build/web && godot --headless --path game --export-release Web ../build/web/index.html
```

`./build.sh` also exports a debug Android APK, and `./build.sh install` installs and launches it over `adb`. The app id
is `com.hillgame.demo`. It needs the Android export templates and SDK build tools, and reads these environment
variables:

| Variable | What for |
|---|---|
| `GODOT` | Path to the Godot 4.7 binary (default: `godot` on your `PATH`) |
| `JAVA_HOME` | JDK 17 or newer |
| `ANDROID_HOME` | Android SDK folder |
| `GODOT_ANDROID_KEYSTORE_DEBUG_PATH`, `_USER`, `_PASSWORD` | The debug keystore Godot signs with. Path and alias have the usual defaults. The password is not stored in the repo, so export it yourself |

## What is tested and what isn't

The headless tests in `game/tests/` cover upgrade costs and effects, terrain that comes out the same from the same
seed, flip counting, pausing, how the chosen vehicle and its upgrades change a run, the sound switches, buying, the save
file and keeping the screen clear of a camera cutout. That is 258 checks, plus a separate audio check.

As of 24 December 2026, with Godot 4.7.2:

- `./build.sh test` passes on GitHub's Linux runner.
- In the tests, a hatchback with every upgrade at level 10 covers 19.9 m in the first two seconds of full gas and a
  stock one 13.3 m.
- On 22 December a test bot drove all four vehicles on all four stages, 20 s of game time each, with no physics
  instability. The suspension and terrain code have not changed since.
- The screens were looked at in a web export at 1280 x 720 and 2400 x 1080.
- The published web build loads in headless Chrome, turns music on and drives, with no console errors.

Not done or not checked:

- This version has not run on a phone, so frame rate, the pen shader's cost, safe areas and feel are unknown. An
  earlier build with different art ran on a budget Android phone.
- The Android APK has not been exported since the redesign.
- Nobody has judged the sound by ear. The tests only check that the right sounds play and that the switches mute them.
- On the Arctic stage the test bot gets stuck at about 44 m in a stock hatchback or pickup, so that stage needs tuning
  or a check with a person driving.

## Layout

```
game/
  project.godot, main.tscn   a run (main.gd): terrain, vehicle, HUD, pickups, stunts
  ui/menu.tscn               main scene: home, garage, stages and settings
  shaders/                   the pen pass
  scripts/
    game_state.gd            autoload: coins, owned items, upgrades, best distances, settings, save file
    catalog.gd               vehicles, stages, upgrades, prices
    vehicle.gd, vehicles/    suspension, drive, dummy; one spec file per vehicle
    stages/                  stage data, terrain height functions, scenery
    notebook/                papers, pen colours and hand-drawn marks
    ui/                      menu screens and widgets, drawn in code
    audio/                   synthesised engine, effects and music, plus audio_test.gd
  fonts/                     three fonts and their licences
  tests/                     headless tests; run_all.gd runs them all
build.sh, env.sh             import, test and Android export
```

## Credits and licence

The code, shaders, drawings, sound and icon were made for this repository. The only third-party files are the three
fonts in `game/fonts/`, each next to its licence: Permanent Marker by Font Diner (Apache 2.0), Patrick Hand by Patrick
Wagesreiter (SIL OFL 1.1) and Archivo Black by the Archivo Black Project Authors (SIL OFL 1.1). The game is built with
the Godot Engine (MIT licence), which is not bundled.

Released under the [MIT licence](LICENSE).
