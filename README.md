# Last Orbit

A first-person roguelike shooter about being the last person aboard a space station full of greys. Built in Godot 4.7.

![A crew member locked in a pod](docs/crew.jpg)
![The Salamander flamethrower](docs/salamander.jpg)

## Play it

Download the zip from the Releases page, unzip it and run `LastOrbit.exe`. Windows only. Windows may warn you about it, because the file isn't signed.

## What's in it

- Random floors of 18 to 22 rooms, each with three small jobs and crew to rescue
- 76 weapons on five hand-animated frames, including a flamethrower
- Six ways to play: a story run, endless Outbreak rounds, a timed evacuation, a boss rush, a gun ladder and an endless descent
- Upgrade cards, five skill trees, perk machines and a Workshop for permanent upgrades
- Mouse and keyboard, gamepads, and Steam Controller through Steam

Somebody on the title screen doesn't look very well.

## Controls

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Move, run, jump | WASD, Shift, Space | Left stick, click it, A |
| Dash | Q | B or LB |
| Fire, aim | Left and right mouse | RT, LT |
| Reload, use | R, E | X |
| Melee | V | RB |
| Skills, ultimate | Tab, G | View, D-pad down |
| Full map | Hold M | |

## Open the project

Open `project.godot` in Godot 4.7.2 or later. The first import takes a minute. The levels, menus and effects are built by the scripts in `scripts/`, so there is only one scene.

Tests run without a window, for example:

    godot --headless --fixed-fps 60 -s res://tests/modes.gd -- --part=0

## Credits

Made by VibratingCode with Claude Code. Runs on [Godot Engine](https://godotengine.org), used under the [MIT license](https://godotengine.org/license).
