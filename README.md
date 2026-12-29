# Cow Racing

Play it in a browser, on a phone or a computer: https://workplacenorth.github.io/cow-racing/

Cows on wheels, sliding round banked dirt tracks, with an optional caravan on the back.
The handling is modelled on the feel of Super Skidmarks (Amiga): the nose turns first and the
cow follows, so you have to turn before you reach the corner.

## Controls

| Key | What it does |
| --- | --- |
| Left / Right | Steer, on the road and in the air |
| Z | Power |
| X | Brake and reverse |
| T | Tuning panel: power, grip, steering, caravans |
| V | Following camera or whole track |
| R | Put your cow back on the road |
| Esc | Pause |

The right hand steers, the left has power and brake. One player uses the keyboard, and more can join with gamepads. Choose cows and players in the options menu.

On a phone the left thumb has a forward button with a smaller reverse and brake button below it, and the
right thumb has a steering slider. Pause and "back on the road" are at the top right; tuning and camera are
in the pause menu. The code is in `globals/touch.gd`. `web/patch_engine.py` changes the exported engine so
that the picture can be turned on a phone held upright, and `web/build.sh` runs it.

## Practice

PRACTICE on the menu puts your cow alone on Daisy Field to try one handling setting at a time, for as
many laps as you like. Your choices are listed under the panel. They are saved when you go on or back.

| Key | What it does |
| --- | --- |
| 1, 2, 3 | Switch this setting to low, medium or high |
| N | Keep that level, next setting |
| B | Keep that level, back one setting |

## Jumps and leaving the road

White dashes mark the top of a hump. In the air a cow keeps whatever spin, pitch and roll it left
with, and you can still turn it a little. Hard or lopsided landings unsettle it. An invisible
barrier above the timber one keeps cows on the track however high they bounce.

## Finding your cow

A race opens close up on your cow and pulls back as the lights count down; press power to skip it.
Your cow has a yellow YOU tag, and a yellow ring on the ground that also shows where a jump will land.

## Power and moos

Power and cornering share the same grip, so full power through a bend makes a cow run wide. Lift off and
the front wheels bite, which tightens the line. Let go
of the steering and the nose swings back straight. Cows only moo after a very hard blow that involves the player.

## Tracks

Daisy Field is the one being tuned first: `farm/easy_track.gd` holds its layout, its size (which sets
how wide the road is) and where its humps are. A tile named twice in the road is a level crossing.
Milky Way is the big one, in the same file, which also says where the oil, the mud and the ford are. What
they do to a cow is in `scripts/vehicle.gd` (the `OIL_`, `MUD_` and `WATER_` numbers). The arrows before each
crossing are painted by `farm/road_patches.gd`, and the WRONG WAY sign is `scripts/wrong_way.gd`.

## Running it

Open the folder in Godot 4.7 and press Play, or export the "Web" preset.

- Cow against cow races without a screen: `godot --headless --fixed-fps 60 res://tools/race_check.tscn -- paris rain caravans detail`
- How the handling responds: `godot --headless --fixed-fps 60 res://tools/handling_check.tscn`
- Whether the barriers hold: `godot --headless --fixed-fps 60 res://tools/barrier_check.tscn -- paris`
- How a caravan swings, drags and hits: `godot --headless --fixed-fps 60 res://tools/caravan_check.tscn`
- How oil spins a cow, and whether the WRONG WAY sign comes up: `godot --headless --fixed-fps 60 res://tools/oil_check.tscn -- paris`
- Whether practice mode changes and saves the right numbers: `godot --headless --fixed-fps 60 res://tools/practice_check.tscn`
- Draw the track pictures on the menu again, after changing a layout: `godot --rendering-driver opengl3 res://tools/render_previews.tscn`
- The web page around the exported game is in `web/`; `web/build.sh` makes the whole thing.

## Credit and licence

Built on [President Grand Prix](https://github.com/yphil-dev/president_racer) by yphil, under the
GNU GPL v3 (see LICENSE). This version is under the same licence.

Every edit is listed in CHANGES.md. Changed in December 2026: cows, carts and caravans replace the drivers and cars; new handling and
computer drivers; banked corners; farm scenery; new sounds, portraits and menus; following camera
and tuning panel. Super Skidmarks was made by Acid Software. This is an independent homage and
uses none of its files.
