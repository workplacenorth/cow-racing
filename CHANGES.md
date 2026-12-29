# Cow Racing change log

Every edit to the game, newest first.

## Version 20, 29 December 2026

Oil

- Oil patches: two on Daisy Field and five on Milky Way. They are black with a rainbow edge, and always leave room to drive past.
- Driving over one at speed spins your cow about once round, sliding on the way it was going. Steering and power do nothing for just over a second.
- Any cow can be spun, so you can knock another cow into one. The computer cows steer round them.
- Practice has no oil, so that it does not upset a test.

Wrong way

- A red WRONG WAY sign comes up when your cow has faced backwards for half a second. Its arrow points along the road as you see it on the screen.

Crossings

- White arrows on the road before every level crossing show which way to go, with one more on the far side.

Milky Way

- About a third shorter: 60 pieces of road instead of 92. A computer cow's lap takes about 47 seconds instead of 75. No track should be longer than this.
- It still has three level crossings, the ford, two humps and mud. There are six mud patches instead of ten.
- Every hump on Daisy Field and Milky Way has straight road after it, so nothing is hidden behind a jump.

The cows, the caravans and the handling are unchanged. The three older tracks have no oil or arrows.

## Version 19, 29 December 2026

- If the game cannot start, the start page now says why in plain words: the game files did not arrive, there are no 3D graphics, or it stopped while loading. A short line of details shows how far it got.
- Before this, a phone without 3D graphics showed a Race button with nothing behind it, and a phone that ran out of memory stopped without a word.

The game itself is unchanged.

## Version 18, 29 December 2026

Driving by touch

- Left thumb: a big forward button, and a smaller reverse button below it that also brakes. You can slide the thumb from one to the other.
- Right thumb: a steering slider. The further you push it the harder the cow turns, and it springs back to the middle when you let go. It also turns the cow in the air.
- Two small buttons at the top right: put my cow back on the road, and pause.
- The camera sits so that your thumbs and the slider do not cover your cow.
- The touch controls only appear on a touch screen, and go away if a key is pressed. Keyboard driving is unchanged.

The rest of the game by touch

- Menus work by tapping. A long press on a cow in the options does what a right click does on a computer.
- The pause menu has TUNE (the sliders, larger and in two columns) and CAMERA buttons.
- In practice you tap a level to try it, and tap BACK or KEEP, NEXT to move between settings.
- The button after a race is bigger. It works even while the other thumb is still on the screen.

Fitting a phone

- The game is always drawn sideways. If the phone is held upright the picture is turned, so you just turn the phone.
- It asks the phone for full screen when you press start. Some phones or apps may refuse.
- The picture is drawn with less detail on a phone, and drops further by itself if the phone cannot keep up. Rain and snow are thinner.
- Three pictures were stored in a form that only computers can read. They now load on phones too.

Checked in a simulated phone only, not on a real one, so real speed is not known.

## Version 17, 29 December 2026

Milky Way, a new track

- More than three times as long as Daisy Field. A computer cow's lap takes about 75 seconds.
- Three level crossings. Each is the end of a loop, so the leaders can meet the stragglers there.
- A stream runs across the back straight. The ford slows you a little and holds the tyres less well.
- Ten patches of sticky mud, all on straights. Each covers one side of the road and leaves about four metres clean on the other. Two of them sit one after the other on opposite sides, so you have to weave.
- Driving through the middle of a patch costs most of your speed. Clipping the edge costs less.
- Water and mud spray up from the wheels, with a splash sound.
- Two humps.
- The computer cows steer for the clean side, but can still slide or be pushed into the mud.

Everything else

- The track selector has room for five tracks, in smaller pictures.
- On a long track the last cows get longer to finish after the winner comes in: 31 seconds on Milky Way, 15 as before on the others.
- The other tracks have not changed.

## Version 16, 29 December 2026

- The game now starts behind the first screen and gets Daisy Field ready there. The button counts up and turns to Race when everything is done, so the track selector opens as soon as you click.
- The preparation is cut into small steps, one kind of surface at a time, so the browser is never held up for long. If a step ever gets stuck, the button opens after 20 seconds anyway.
- The four track pictures are drawn beforehand and stored with the game. Before, the menu built all four tracks every time it opened just to take their pictures. That was most of the wait.
- The first race on Daisy Field also starts with a shorter pause.
- The bird sounds on the menu are gone. The menu is quiet apart from its button sounds.

After changing a track's layout, draw its picture again with tools/render_previews.tscn.

## Version 15, 29 December 2026

Pull

- When the caravan swings wide, the tow bar binds and its weight drags the cow's back end round. The further it has swung, the less the steering can do about it while you stay on the power.
- Lifting off gives the steering back, so a swing can be caught.
- The caravan used to fold as far as 170 degrees, right round to the front of the cow. Now it folds about 80 degrees at most.
- Slowing down no longer folds the two up every time.

Weight and size

- The caravan is a fifth bigger, and heavier (trailer weight 0.65, was 0.5).
- It is solid along its whole length, where only a ball in the middle was before. It can't pass through its own cow, and it pushes other cows aside.

Weapon

- A swinging caravan knocks other cows off their line and turns them. The faster the swing and the heavier the caravan, the harder the hit.

Driving without a caravan has not changed. Known: with caravans on, a computer cow can get knocked about so much that it runs out of time, more often on the three tracks other than Daisy Field.

## Version 14, 29 December 2026

- The left and right arrows steer. Z is power and X is brake and reverse.
- Z and X no longer steer. The up and down arrows no longer drive, so the steering hand can't brake by accident. They still move through the menus.
- The start page, the options menu and the README show the new keys.

## Version 13, 29 December 2026

Keys

- Up is power and Down is brake. Z steers left and X steers right. The left and right arrows still steer too.
- WASD is gone. It was also the second set of keys for two people on one keyboard, so a second player now needs a gamepad.
- The camera key moved from C to V, because C is right beside X.
- The start page, the options menu and the README show the new keys.

Results page

- One list from first at the top to last at the bottom, in place of six cards in a grid that showed no position.
- Each row starts with a large 1ST, 2ND, 3RD and so on, in gold, silver and bronze for the first three.
- Your row is yellow, and the heading says where you came, such as "YOU CAME 3RD".
- Each row shows the race time, how far behind the winner, and the best lap. A cow that ran out of time says "Did not finish".

## Version 12, 29 December 2026

Standard setup

- A new setup is now the standard one: power 30, top speed 18, grip 7.8, slide grip 0.98, steering 7, steering bite 16, stability 1.42, gravity 2.32, air turn 1.44. Trailer weight stays at 0.5. Your own saved sliders are untouched.

Steering

- Lifting off the power now tightens the line. The front wheels bite and bend the cow's path towards where the nose points, and the engine slows it a little. Full power still pushes wide.
- New setting "lift turn" (standard 1.5, from 0 to 3) for how strong that is. It has a slider and a place in practice, after grip.
- The nose can be steered off the power even at a crawl.
- Holding the turn off the power rolls the cow round a circle about 2 metres in radius at its tightest, so it does not spin on the spot.
- Braking with the nose turned in used to push the cow towards the outside of the bend. Brakes now work against the way the cow travels.
- Full power takes a little less grip away from cornering (0.5, was 0.6).

Computer cows

- They notice sooner when they are stuck against a wall, and drive gently for four seconds after being put back on the road.

Known: with this setup a computer cow sometimes fails to finish on Hay Hollow. Daisy Field is fine.

## Version 11, 29 December 2026

- In practice, 1, 2 and 3 switch the current setting to low, medium or high and stay on it, for as many laps as you like.
- Nothing moves on by itself any more, neither the level nor the setting.
- N goes to the next setting and B goes back one. T still opens the sliders.
- Going on or back keeps and saves the level you were on. A level you are only trying is not saved.
- Each setting starts at your own number, so passing one by changes nothing.
- A list called "Your choices" builds up under the panel, with each setting, its level and its number.
- Going back to a setting shows the same three levels, with your first number still marked, so a choice can be changed or undone.
- Lap times only count whole laps at one level.

## Version 10, 29 December 2026

- New PRACTICE button on the menu. Your cow is alone on Daisy Field, on a dry track by day, and the laps never run out.
- One setting changes at a time while the others stay at your numbers. It runs a lap each at low, medium and high, does that twice, then moves on to the next setting.
- Medium is your own number. If your slider is already at one end, your number becomes the low or the high one instead.
- A panel shows the setting, what it does, the three levels with their numbers, and your best lap at each. Each change is also announced in large letters.
- 1, 2 or 3 keeps that level and moves on. N skips to the next setting and B goes back one.
- Your saved sliders only change if you keep a level or move a slider yourself.
- The order is power, grip, gravity, steering, stability, slide grip, top speed, steering bite, air turn, then trailer weight if caravans are on.

For later, not built yet: playing conditions that set several numbers together, such as low power, mud or different gravity.

## Version 9, 29 December 2026

**Leaderboard**
- One short line for each cow: place, face, name and metres behind the leader. Your line is solid yellow.
- One lap count and one clock at the top, instead of a running clock for every cow.
- The lines swap places in a third of a second. It used to take over a second, so they often overlapped.

**Position indicator**
- Fixed: places were worked out from laps plus distance, but laps were counted from the finish line and distance from the front of the grid. Every cow seemed to jump almost a whole lap at the line.
- A cow must now be 80 cm ahead before two cows swap places, so side by side no longer flickers.
- In the same test race, places changed 60 times before and 16 times now.
- Laps are counted from the distance raced along the road, so a lap can't be missed or gained by a short cut.

**Level crossing**
- Daisy Field is longer, about 25 seconds a lap (was 17), and the road now crosses itself on the flat. The barriers open there, and red and white signs mark it.
- Between the two passes is a small banked bowl, so the leaders come back across while others are still arriving.
- A cow that takes the wrong turn at the crossing is put back on its own road after about a second.

**Banking**
- A banked corner now presses the cow on to the road, so it holds better there. The effect grows with the slope.
- Bends that follow on round the same middle, such as the bowl and the hairpin, stay banked all the way through instead of flattening out halfway.
- The way on and off a bank is smoother.

The slider numbers are unchanged, and moved sliders stay where they are.

## Version 8, 28 December 2026

- An invisible barrier now rises from the top of the timber one, far above jump height, on every track.
- Far fewer moos. Only your cow moos, or a cow that you hit, and only after a really hard blow (more than twice as hard as before). After any moo, the whole herd stays quiet for 15 seconds.
- The handling numbers and the way the cows drive are unchanged, and moved sliders stay where they are.

**Test result:** cows thrown hard and high at the barriers, 1,416 times round Daisy Field, half of them at the lowest gravity setting. None got out. Before, 524 did. On the other tracks a few still get out near junctions and ramps.

## Version 7, 28 December 2026

**Control**
- A cow resists being turned too far sideways, and its nose swings back straight when you let go of the steering. There is a new slider for this, called stability (2.0).
- More grip (18, was 12), and more of it left once sliding (0.75, was 0.55).
- Full power takes less grip from cornering than in version 6 (60%, was 85%) and barely swings the back end.
- Power stays at 17. Top speed is 12, was 12.5.

**Weight**
- Cows hold their speed for longer when you lift off, and answer the steering slightly more slowly (6, was 7).
- A hit now shoves both cows apart and hardly turns them. Before, it mostly spun them.
- Hard hits jolt the camera and make a deeper thud.

**Gravity**
- Gravity raised from 1.0 to 1.7, and its slider now goes up to 4. Jumps are about half as long. You can still turn in mid-air.

**Test result:** six cows driven like a person on a keyboard, one race on Daisy Field. Spins: 32 in version 5, 68 in version 6, 1 now. None left the road.

**Sliders:** any that were moved go back to standard once, because the old numbers no longer mean the same thing.

## Version 6, 28 December 2026

**Sounds**
- A cow now moos only after a hard knock from another cow, or a hard hit on a barrier. The harder the knock, the louder the moo.
- After a moo, that cow stays quiet for at least 4 seconds. Each cow keeps its own pitch.
- The moo itself is new: shorter, sharper and raspier.
- Removed the moos at the start of a race, on braking, on being put back on the road and on choosing a track.
- Removed the moos and cowbells from the menu background, which is now a breeze and birds.
- Removed the moos from the win and lose tunes.

**Power**
- Power raised from 11 to 17, and top speed from 10.5 to 12.5. The power slider now goes up to 30.
- The engine keeps pulling harder at high speed. Before, it faded early.
- Power takes more grip away from cornering (85% at most, was 65%), and it swings the back end out further.
- The computer cows have the same extra power.
- Anyone who had not moved the sliders gets the new numbers. Sliders that were moved stay where they were left.

**Fixes**
- A computer cow put back on the road could keep driving at the barrier it had just hit, over and over.
- The project history file could not be opened, because it was missing the original game's history. It is now complete.

## Version 5, 28 December 2026

- The race opens close up on your cow, then the camera pulls back as the lights count down. Pressing power skips it.
- More space between the cows on the Daisy Field starting grid.
- Your cow has a yellow YOU tag and a yellow ring on the ground for the whole race, and YOU in the race list.
- You keep the same cow every race. It used to be picked at random.

## Version 4, 28 December 2026

- Daisy Field reshaped: wider road, two humps and no ramps.
- You can turn properly in mid-air, and the flight bends a little the way you steer.
- W and S for power with the arrows for steering, so each hand has one task. All WASD or all arrows work too.
- Computer cows ease off when they are well ahead of you, to keep the race close.

## Version 3, 28 December 2026

- The camera follows your cow and looks up the road towards the next corner. C switches to the whole track.
- Cows fly: they keep their spin, pitch and roll in the air, and a hard or lopsided landing unsettles them.
- Humps in the road, and low barriers that a flying cow can clear.
- Grass has half the grip. A cow left on it is put back on the road after a couple of seconds.
- Cows that collide off-centre spin each other, on the road or in the air.

## Version 2, 28 December 2026

- New handling. The nose turns first and the cow follows, and power and cornering share the same grip.
- Banked corners.
- Optional caravans that try to bring the back end round.
- Tuning panel on T, to change the feel during a race.
- Playable web page.

## Version 1, 28 December 2026

- President Grand Prix by yphil turned into Cow Racing: six cows on wheels replace the drivers and cars.
- Farm scenery and dirt tracks, with new names, portraits, menus and sounds.
