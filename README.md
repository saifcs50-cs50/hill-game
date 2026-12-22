# Hill Game

[![test](https://github.com/saifcs50-cs50/hill-game/actions/workflows/test.yml/badge.svg)](https://github.com/saifcs50-cs50/hill-game/actions/workflows/test.yml)

An offline 2D hill-climb racing game for Android, made with [Godot](https://godotengine.org) 4.7 and GDScript. You
drive over endless hills, collect coins and fuel, earn extra coins for flips and long jumps, and spend them on
vehicles, stages and upgrades. I'm building it towards a Play Store release; this repository is the prototype.

There are no ads, no in-app purchases and no network code. Coins only come from driving and every price is fixed, so
nothing is a random reward or a paid roll. All graphics and sound are made in code: apart from the app icon
(`game/icon.svg`, a hand-written SVG) and three open-licence fonts in `game/fonts/` there are no image or audio files.

## Driving

Godot's built-in 2D physics runs at 120 Hz with interpolation. Each wheel sits on a groove joint with a spring and
damper driven by script, and each vehicle has its own drive and grip numbers. The driver is a crash-test dummy that
is thrown out when the car lands on its head, and the crash plays in slow motion.

The first demo felt too planted when I played it, as if the car was stuck to the hill. I retuned it with gravity at
820 px/s² on the normal stages (100 px is one metre), softer and longer suspension, more power, some bounce in the
tyres and extra kickers in the terrain.

## Vehicles, stages and stunts

Four vehicles: a hatchback (the starter), a 4x4 pickup, a monster truck and a supercar, each with its own physics
numbers and code-drawn art in `game/scripts/vehicles/`.

Four stages, each with its own gravity, ground friction, sky and parallax scenery: Meadow, Desert, Arctic (icy flats,
low grip) and Moon (low gravity, craters and ramps). Terrain is generated from a seed in chunks around the car and
freed behind it. Air time and flips pay coins, with a combo multiplier for tricks landed back to back.

## Menus and saving

The garage sells vehicles and four upgrades (engine, suspension, tyres, fuel tank) with ten levels each. Other screens
pick a stage, switch music and sound, and erase progress. Progress is saved to `user://save.cfg` in the app's own data
folder, and a damaged save is set aside instead of crashing the game.

## Sound

`game/scripts/audio/` synthesises a four-layer engine sound that follows wheel speed, effects (coin, fuel, landings,
crash, trick, UI) and percussion-only music with one groove per stage. Music is off until you switch it on in
Settings. The two switches there mute the music and the effects, engine included.

## Controls

Hold the right half of the screen for gas and the left half for brake and reverse; the two on-screen pedals light up
when pressed. On a computer, use the Right and Left arrows, or click either half of the window (mouse clicks are
emulated as touches). In the air, the same inputs rotate the vehicle.

Android Back, Escape or the button in the top right corner pauses a run. Quitting from there keeps the coins you
collected.

## Build and run

You need Godot 4.7 (the standard build, not .NET). The project uses the GL Compatibility renderer.

Open `game/project.godot` in the Godot editor and press play, or from a terminal:

```bash
godot --path game
```

The headless tests in `game/tests/` cover upgrade costs and effects, terrain determinism, flip counting, pausing, how the
chosen vehicle and its upgrades change a run, the sound switches, buying and the save file, and keeping the screen
clear of a camera cutout. There is a separate audio check in
`game/scripts/audio/audio_test.gd`:

```bash
godot --headless --path game --import
godot --headless --fixed-fps 60 --path game -s res://tests/run_all.gd
godot --headless --path game -s res://scripts/audio/audio_test.gd
```

`build.sh` does the import, the tests, the audio check and a debug Android export (`./build.sh test` stops before the
export, and is what CI runs).
It reads its settings from environment variables, listed at the top of `env.sh`:

| Variable | What for |
|---|---|
| `GODOT` | Path to the Godot 4.7 binary (default: `godot` on your `PATH`) |
| `JAVA_HOME` | JDK 17 or newer, for the APK export |
| `ANDROID_HOME` | Android SDK folder, for the APK export |
| `GODOT_ANDROID_KEYSTORE_DEBUG_PATH`, `_USER`, `_PASSWORD` | The debug keystore Godot signs the APK with. Path and alias default to the usual debug-keystore location and alias; the password is never stored in the repo, so export it yourself |

The APK export also needs the Godot 4.7 Android export templates and the Android SDK build tools.
`./build.sh install` then installs and launches the APK over `adb`. The app id is `com.hillgame.demo`.

## What works so far

Checked on the current tree, on a Mac with Godot 4.7.2:

- The headless tests and the audio check pass.
- The run uses the vehicle, upgrades and fuel tank from the garage. In the tests, a hatchback with every upgrade at
  level 10 covers 19.9 m in the first two seconds of full gas and a stock one 13.3 m.
- The test bot drove each of the four vehicles on each of the four stages for 20 s of game time, headless, with no
  physics instability.
- `build.sh` exported a debug-signed APK of about 28 MB from an earlier version.

Not done or not checked:

- Nobody has judged the sound by ear yet. The tests check that the right sounds play and that the switches mute them.
- On the Arctic stage the test bot gets stuck at about 44 m with a stock hatchback or pickup, so that stage needs
  tuning or a check with a person driving.
- This version hasn't been measured on a phone. An earlier build ran on a real Android phone, but frame rate with
  several vehicles, other devices and the final audio mix are unchecked.
- The screens are laid out for a wide landscape viewport (1280 x 720, scaled).

## Layout

```
game/
  project.godot, main.tscn       run scene (main.gd): terrain, vehicle, HUD, pickups, stunts
  ui/menu.tscn                   main scene: home, garage, stages and settings screens
  scripts/
    game_state.gd                autoload: coins, owned items, upgrades, best distances, settings, save file
    catalog.gd                   shared data: vehicles, stages, upgrades, prices
    vehicle.gd, vehicles/        suspension, drive, dummy; one spec and art file per vehicle
    stages/                      stage data, terrain height functions, decoration, sky and parallax
    ui/                          menu screens and widgets, all drawn in code
    audio/                       synthesised engine, sound effects and percussion music, plus audio_test.gd
  tests/                         headless tests; run_all.gd runs them all
build.sh, env.sh                 import, test and Android export
```

## Credits and licence

The code, the shaders, the generated graphics and sound, and the icon were all written for this repository. The only
third-party files are three fonts in `game/fonts/`, each next to its licence: Permanent Marker by Font Diner (Apache
2.0), Patrick Hand by Patrick Wagesreiter (SIL OFL 1.1) and Archivo Black by the Archivo Black Project Authors (SIL OFL 1.1). It is built with the [Godot Engine](https://godotengine.org) (MIT
licence), which is not bundled.

Released under the [MIT licence](LICENSE).
