# Grand Strategy (working title)

A Hearts of Iron IV–style grand strategy war game set in an alt-history **future**,
with multiple timelines to start from. Built in **Godot 4**.

## Status — Slice 1: interactive scenario map
- Loads `The World` scenario (`assets/The_World.png`, a mapchart political map).
- **Pan** with right-drag, **zoom** with the mouse wheel.
- **Left-click** a territory → the game samples the pixel colour, matches it to the
  nearest nation in `data/nations.json`, and shows that nation's name, overlord
  (if a puppet) and flag in the side panel.

### Known limitation
Puppet states are drawn in their overlord's colour on the source map, so
pixel-colour lookup can't always tell a puppet from its master. True
**state/province** selection needs a *province-ID map* (every province a unique
solid colour) — that's the next asset to create.

## Project layout
```
project.godot            Godot project config (GL Compatibility — works on Raspberry Pi)
scenes/Main.tscn         Entry scene (just hosts the World script)
scripts/World.gd         Map loading, camera, pixel-pick, HUD
data/nations.json        Nation palette: name, colour, flag, overlord
assets/The_World.png     Scenario map
assets/flags/*.png       National flags
tools/extract_legend.py  Pulls faction colours out of a mapchart legend
```

## Running it
You need the Godot 4 editor (not yet installed on this machine).

On Raspberry Pi (aarch64) / Linux:
1. Download the **Godot 4.3 Linux (ARM64)** build from https://godotengine.org/download
2. Make it executable and run it:
   ```
   chmod +x Godot_v4.3-stable_linux.arm64
   ./Godot_v4.3-stable_linux.arm64 --path /home/vader/Development/grand-strategy
   ```
   (or open the editor and *Import* this folder's `project.godot`)
3. Press **F5** to play.

## Adding the other two timelines
Drop each scenario's PNG in `assets/`, add a matching `data/<scenario>.json`
(run `tools/extract_legend.py` to grab its colours), and we'll add a scenario
picker on launch.
