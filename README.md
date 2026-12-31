# Cosmic Platformer

A 2D action platformer set in the ruins of a cosmic civilisation. Cross fifty hand-made levels, from broken bridges and overgrown gardens to a forge that never cooled and the stars above it all. Sneak past guards with a dagger or shoot your way through, and find out who built this place and what became of them.

**This is an early alpha.** Expect rough edges, and please tell me about them.

![Facing the Keeper of the Fires in the Star Forge](docs/screenshots/keeper.png)

## Download

| System | File |
|---|---|
| Windows (64-bit) | [cosmic-platformer-0.16.0-alpha-windows.zip](https://github.com/cave-nerd/cosmic-platformer/releases/download/v0.16.0-alpha/cosmic-platformer-0.16.0-alpha-windows.zip) |
| Linux (64-bit) | [cosmic-platformer-0.16.0-alpha-linux.zip](https://github.com/cave-nerd/cosmic-platformer/releases/download/v0.16.0-alpha/cosmic-platformer-0.16.0-alpha-linux.zip) |

There's nothing to install. All versions are on the [releases page](https://github.com/cave-nerd/cosmic-platformer/releases).

**Windows:** unzip the file, then run `cosmic-platformer.exe`. Windows will probably warn about an unknown publisher because the game isn't signed. Choose **More info**, then **Run anyway**.

**Linux:** unzip the file, then run `./cosmic-platformer.x86_64`. If it won't start, run `chmod +x cosmic-platformer.x86_64` first.

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Move | Arrows or A / D | Left stick or D-pad |
| Jump, double jump | Space | A |
| Attack | Z, X, J or left click | X |
| Dash | Shift or K | B |
| Swap weapon | E, mouse wheel or 1 to 5 | Y |
| Pause | Esc | Start |
| Fullscreen | F11 | |

Jump while sliding down a wall to kick off it. Enemies can't see you while you hold the dagger, but bosses can.

## What's in it

- **50 levels** in five zones. Every one is designed by hand, and each zone has its own ways to get around and its own bosses.
- **Two modes.** Adventure has checkpoints. Rogue gives you one life for the whole run.
- **Four difficulties:** Story, Light, Normal and Hard, each with its own saved run. Pick Story if you mostly want to see where it goes.
- **Five weapons**, from a stealthy dagger to a cannon that shoots straight through enemies.
- **A shop** between levels where you spend the orbs you collect.
- **Fifty hidden relics**, one in each level. Each has its own small story, they come in five sets of ten, and each full set earns you something.
- **Four endings**, each with a scene of its own. Which one you get depends on what you do and what you found.
- **A story** told in an opening scene, carved stones and what you find along the way.
- **Something older**, for anyone who stops to read the stones.
- **Practice mode** for jumping straight to any level.

### The five zones

| Levels | Zone | What's there |
|---|---|---|
| 1 to 10 | Cosmic Ruins | Crumbling bridges, laser locks and springboards |
| 11 to 20 | Void Depths | Updrafts to ride, stone presses and levels in the dark |
| 21 to 30 | Nebula Gardens | Flowers that open and close, and vines to swing on |
| 31 to 40 | Star Forge | Conveyor belts, and anvils that light up bridges when you hit them |
| 41 to 50 | Eternal Sanctum | Stars to leap between, and platforms that come and go with day and night |

| | |
|---|---|
| ![The Sunken Hall, in the Cosmic Ruins](docs/screenshots/hall.png) | ![The Breathing Deep, in the Void Depths](docs/screenshots/depths.png) |
| ![Opening Hours, in the Nebula Gardens](docs/screenshots/blossoms.png) | ![The Sowers' Sky, in the Eternal Sanctum](docs/screenshots/sky.png) |

## Helping me test

Start with **Adventure**, pick the difficulty that suits you and see how far you get. To look at a later zone, jump straight there with **Practice**. I'd love to know:

- Which difficulty did you pick, and did it feel right?
- Where did you get stuck, bored or annoyed?
- Was anything unclear or unfair?
- What was fun?
- How do the sound and music come across?

Tell me directly, or [open an issue](https://github.com/cave-nerd/cosmic-platformer/issues/new/choose) if you have a GitHub account.

### The play log

The game keeps a log on your own computer so I can see which levels are too hard. It records levels, deaths and their causes, times, the game version and whether you're on Windows or Linux. **The game never sends it anywhere.** To share it, choose **Options > Open the play log folder** and send me `playtest_log.csv`.

## Known issues

- The four difficulties are new and still need balancing with more players, especially in the later zones.
- There's no Mac version.

## Make your own version

The whole game is open source, and you're welcome to change it, build on it and share what you make.

1. Get [Godot 4.6](https://godotengine.org/download) (the standard version, not .NET).
2. Clone this repo, then import `project.godot` in Godot.
3. Press F5 to play.

Good places to start:

| To change | Look at |
|---|---|
| Levels 2 to 50 | `scripts/HandmadeLevels.gd`: each level is a short list of platforms, enemies and rewards |
| Level 1 | `scenes/World.tscn` |
| Difficulty, healing and starting health | The top of `scripts/GameManager.gd` |
| Weapons and movement | `scripts/Player.gd` |
| Sounds and music | `tools/make_sounds.py`, or replace any WAV in `sounds/` |

[GAME_DESIGN.md](GAME_DESIGN.md) explains how everything fits together.

On Linux, run the tests with `GODOT=/path/to/godot tests/run.sh`. They include a bot that walks every level from 2 to 50 to prove it can be finished. `GODOT=/path/to/godot tools/export.sh` builds the Windows and Linux zips, once you've installed Godot's export templates.

Pull requests are welcome. For a big change, please open an issue first so we can talk it through.

## Licence

The code, art and sounds are under the [MIT licence](LICENSE): use them however you like, as long as you keep the licence notice.

Made with [Godot Engine](https://godotengine.org). Licences for Godot and its components are in [THIRD_PARTY_LICENSES.txt](tools/THIRD_PARTY_LICENSES.txt).
