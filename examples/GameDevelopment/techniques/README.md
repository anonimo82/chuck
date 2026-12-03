# Programming Techniques

Each lesson walks through the runnable example, then proposes a change you can use to test your understanding.

Run commands from the repository root with ChucK 1.5.5.9 on your PATH.

<a id="scroll-gates"></a>

## Hold scrolling until actions are performed

[Open the ChucK script](scroll-gates.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/scroll-gates.ck
```

1. Separate the camera request from the camera coordinate used to draw the scene.
2. When the objectives are incomplete, clamp a request past the gate to the gate coordinate. Do not apply that limit to the player.
3. Release the clamp on the update that reaches the requirement and print the resulting coordinate alongside progress.

**Try it.** Delay the last objective by one frame and identify the additional frame where the camera stays at the gate.

<a id="level-transitions"></a>

## Switch level

[Open the ChucK script](level-transitions.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/level-transitions.ck
```

1. Store the entrance and exit positions for each level in matching arrays.
2. Detect the exit during the update. Increment the level index and replace the position with the next entrance.
3. Test whether the index has reached the end before indexing the new level. The same transition point is where a full game can replace its entities and resources.

**Try it.** Change a level's entrance and confirm it is printed on entry.

<a id="input-combos"></a>

## Detect controller button combinations

[Open the ChucK script](input-combos.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/input-combos.ck
```

1. Store the ordered combo and an index for the part already matched. Supply timestamped press events.
2. On each event, clear stale progress after the timing window. If the event matches the current slot, advance the index.
3. When an unexpected event is itself the first key, keep it as the start of a new attempt. Emit the combo at full length and clear the index.

**Try it.** Increase the last press time beyond the allowed interval and verify the combo no longer fires.

<a id="avatar-selection"></a>

## Select a player avatar

[Open the ChucK script](avatar-selection.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/avatar-selection.ck
```

1. Store avatar names and stats in parallel arrays. Keep a cursor index independent of the final choice.
2. Apply each movement to the cursor and wrap it with a positive modulo. Preview the avatar at that slot.
3. On confirmation, read the chosen avatar's stats once to initialize play.

**Try it.** Add a left move from the first slot and check that it wraps to the last avatar.

<a id="energy-from-repeated-presses"></a>

## Charge an energy bar with repeated presses

[Open the ChucK script](energy-from-repeated-presses.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/energy-from-repeated-presses.ck
```

1. Store the previous and current key states. Count a press only on the transition from released to held.
2. Add a fixed charge per press and cap the bar at its maximum.
3. Save the current key state for the next update. Read the trace to distinguish a held input from repeated presses.

**Try it.** Try a long run of held samples, then alternate held and released samples. Compare the energy gained.

<a id="animated-counter-transfer"></a>

## Animate a transfer between counters

[Open the ChucK script](animated-counter-transfer.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/animated-counter-transfer.ck
```

1. Keep source and destination values separately. Choose a maximum transfer amount per frame.
2. Move the smaller of the remaining source and the frame amount. Add exactly that amount to the destination.
3. Print both values and advance time after each transfer. Stop when the source reaches zero, including any partial final frame.

**Try it.** Change the source to 11 and confirm the last transfer moves one point and the combined total stays constant.

<a id="race-position-and-direction"></a>

## Track race position and detect wrong-way travel

[Open the ChucK script](race-position-and-direction.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/race-position-and-direction.ck
```

1. Represent each competitor by completed laps plus fractional progress on the current lap.
2. Count racers whose total progress is greater than the player’s. Add one to convert the count into a rank starting at first place.
3. Compute the dot product of velocity and the local track tangent. Use a negative threshold to identify motion against track direction.

**Try it.** Reverse the velocity along the tangent and compare direction flags while keeping the race rank fixed.

<a id="target-health-display"></a>

## Show the targeted enemy’s health

[Open the ChucK script](target-health-display.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/target-health-display.ck
```

1. Store health by enemy ID and let each hit identify which enemy it damaged.
2. Subtract damage only from that enemy and clamp its health at zero.
3. Use the latest hit ID to decide which health value to show in the HUD.

**Try it.** Change the final target ID to the first target hit. Check that the HUD continues showing the same enemy instead of switching.

<a id="segment-shots"></a>

## Resolve a shot with a line segment and impact particles

[Open the ChucK script](segment-shots.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/segment-shots.ck
```

1. In this horizontal shot, treat each enemy as a circle centered at its X and Y coordinates. Reject targets whose perpendicular distance exceeds the hit radius.
2. Use the circle equation to compute each intersection’s entry distance along the shot. Compare it with the closest hit and the segment length.
3. Keep the earliest valid entry and emit sparks from that point. The visual effect follows the collision result.

**Try it.** Place two targets in line and swap their array order. The nearer target should still be selected.

<a id="moving-platforms"></a>

## Manage moving platforms

[Open the ChucK script](moving-platforms.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/moving-platforms.ck
```

1. Track the previous platform position and compute its next position from time.
2. While the character stands on the platform, add the platform’s displacement to the character. Apply independent character movement as well.
3. After detachment, skip the inherited displacement. This keeps the character from being dragged by a platform it has left.

**Try it.** Set character movement to zero and inspect whether the relative offset stays constant during contact.

<a id="demo-mode"></a>

## Play a gameplay demo

[Open the ChucK script](demo-mode.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/demo-mode.ck
```

1. Put movement rules in an update function that accepts an action value.
2. Feed recorded actions into the same function in demo mode. Keep replay data separate from the update rules.
3. Check for human input before applying a demo action and return control when it arrives.

**Try it.** Move the interruption earlier and verify that fewer demo actions appear.

<a id="sports-scoring"></a>

## Detect goals and dunks

[Open the ChucK script](sports-scoring.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/sports-scoring.ck
```

1. Use consecutive ball positions to detect a crossing in the required direction. Compute the fraction of the step where it crosses the goal or hoop plane.
2. Interpolate the two coordinates on that plane. Use a rectangle for the goal opening and a radial check for the hoop.
3. Require dunk state as well as a downward hoop crossing to distinguish a dunk from other made shots.

**Try it.** Move the interpolated goal crossing outside the posts or disable dunk state. Compare the printed results.

<a id="checkpoints"></a>

## Restore state and respawn at a checkpoint

[Open the ChucK script](checkpoints.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/checkpoints.ck
```

1. Decide which variables a checkpoint restores. Copy those values into persistent snapshot fields when the checkpoint activates.
2. Continue changing live position and inventory during play. Keep the saved snapshot independent of the live values.
3. On death, restore each selected value from the snapshot before resuming the game.

**Try it.** Change the post-checkpoint coin gain. Check that the amount after respawn still equals the saved value.

<a id="rock-paper-scissors"></a>

## Rock, paper, scissors matchup rules

[Open the ChucK script](rock-paper-scissors.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/rock-paper-scissors.ck
```

1. Assign cyclic IDs to the three choices.
2. Subtract the opponent’s ID and use positive modulo three to keep the result within the cycle.
3. Map the three differences to tie, win, and loss. Print every pairing to check the matchup rules.

**Try it.** Inspect reversed matchups and confirm that a win becomes a loss while a tie stays a tie.

<a id="remappable-controls"></a>

## Remap keyboard controls

[Open the ChucK script](remappable-controls.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/remappable-controls.ck
```

1. Store bindings as a ChucK array keyed by strings. Reserve zero for an unbound key.
2. Before assigning a new key, look it up and reject it if already bound. Copy the chosen action when the key is free.
3. Clear the old binding and report both lookups. Game logic consumes the action number regardless of its key name.

**Try it.** Try binding the jump action to A. The existing movement binding should remain intact.

<a id="one-way-scrolling"></a>

## One-way scrolling

[Open the ChucK script](one-way-scrolling.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/one-way-scrolling.ck
```

1. Compute the desired camera coordinate using a lead distance behind the player.
2. Take the maximum of the old camera coordinate and the current request. This prevents a leftward retreat.
3. Clamp the reported player position to the new left edge so it stays in the playable viewport.

**Try it.** Increase a backward move and confirm that the camera neither retreats nor allows the player behind its left boundary.

<a id="land-on-platforms"></a>

## Detect a landing on an object

[Open the ChucK script](land-on-platforms.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/land-on-platforms.ck
```

1. Store the foot height before and after the movement step. Look for an upper-edge crossing while descending.
2. Solve for the crossing fraction and interpolate the character’s X at that instant.
3. Check that X lies inside the platform’s horizontal span. Resolve a valid contact at the surface in the full simulation.

**Try it.** Shift the horizontal path to cross the edge outside the platform. The height crosses in both cases, but only one is a landing.

<a id="hit-platform-from-below"></a>

## Detect a hit from below

[Open the ChucK script](hit-platform-from-below.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/hit-platform-from-below.ck
```

1. Store the head’s earlier and later heights and the block’s underside height.
2. Check whether the head traverses the underside while rising. Require horizontal overlap at the tested position.
3. Treat strict overlap as a hit. For moving characters, interpolate horizontal bounds at the crossing for finer collision timing.

**Try it.** Move the character’s right edge to exactly the block’s left edge and observe that touching alone does not count.

<a id="screen-clearing-bombs"></a>

## Apply a smart bomb to visible enemies

[Open the ChucK script](screen-clearing-bombs.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/screen-clearing-bombs.ck
```

1. Define the visible horizontal span and compute each enemy’s extent around its center.
2. Require the enemy extent to overlap the viewport. Leave off-screen enemies untouched.
3. Clear ordinary enemies and subtract a fixed amount from the boss. Clamp boss health at zero.

**Try it.** Move the boss beyond the edge and compare its remaining health with the default result.

<a id="room-by-room-scrolling"></a>

## Scrolling one screen at a time

[Open the ChucK script](room-by-room-scrolling.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/room-by-room-scrolling.ck
```

1. Choose a constant room width. Determine the room index by dividing the world position by that width.
2. Change the camera to the new room origin only when the room index changes.
3. Compute local X with modulo and use it to draw the character relative to the room.

**Try it.** Add positions immediately on both sides of a boundary. Watch local X wrap as the camera jumps.

<a id="offscreen-death-fall"></a>

## Fall off-screen while the camera remains fixed

[Open the ChucK script](offscreen-death-fall.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/offscreen-death-fall.ck
```

1. Enter a death animation state with a saved camera coordinate and an initial upward velocity.
2. Apply gravity and integrate the character height at a fixed interval. Keep the camera coordinate fixed.
3. End the sequence once the character falls below the visible range.

**Try it.** Increase the initial upward velocity and compare time to leave the screen without changing the camera.

<a id="carry-and-drop"></a>

## Carry and drop an object

[Open the ChucK script](carry-and-drop.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/carry-and-drop.ck
```

1. While carrying, derive the object’s position from a player attachment point. Do not integrate gravity during this stage.
2. At release, leave the object at its last carried position and begin applying downward acceleration.
3. Integrate fall speed and clamp the object against the ground. A full simulation can also clear velocity when it lands.

**Try it.** Release earlier and compare the starting height of the fall.

<a id="projectile-shapes"></a>

## Change projectile shapes

[Open the ChucK script](projectile-shapes.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/projectile-shapes.ck
```

1. Describe each weapon with a projectile shape and a hitbox size.
2. When spawning a projectile, select both values from the weapon used for that shot.
3. Store those values on the projectile in a game with persistent shots, so switching weapons changes subsequent projectiles only.

**Try it.** Change the shot sequence and verify the trace pairs each shape with the matching radius.

<a id="homing-projectiles"></a>

## Steer a homing projectile

[Open the ChucK script](homing-projectiles.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/homing-projectiles.ck
```

1. Compute the bearing from the projectile to the target on every update.
2. Subtract the current heading and normalize the angle difference with sine, cosine, and atan2. Clamp it to the permitted turn per tick.
3. Update heading and move along cosine and sine at constant speed. Repeating this process produces a curved approach.

**Try it.** Reduce the turn limit and compare the first few positions with the default trajectory.

<a id="variable-height-jump"></a>

## Implement variable-height jumping

[Open the ChucK script](variable-height-jump.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/variable-height-jump.ck
```

1. Start the jump on the rising edge while grounded. Store vertical speed and height independently.
2. When the button is released early and speed is still upward, cap the upward speed to shorten the jump.
3. Apply gravity every tick. Clamp height and clear speed on landing so a later press can jump again.

**Try it.** Hold the key for more samples and compare peak height with the early-release trace.

<a id="high-scores"></a>

## Manage high scores

[Open the ChucK script](high-scores.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/high-scores.ck
```

1. Store a fixed list sorted from highest to lowest. Search for the first entry strictly below the new score.
2. Shift entries one slot down starting with the last slot. Stop when you reach the insertion index.
3. Write the score and print the resulting ranks. Scores below the cutoff leave the list alone.

**Try it.** Try a score below 30 and one above 90. Confirm the list continues to have exactly three entries.

<a id="loading-progress"></a>

## Manage resource loading, with a loading screen

[Open the ChucK script](loading-progress.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/loading-progress.ck
```

1. Divide the generated table into small chunks. Finish all samples in one chunk before reporting progress.
2. Report completed work as a proportion of the total. Advance now after each chunk so other shreds can run.
3. Announce readiness only after the last chunk and inspect a generated sample. If changing the chunk size, use one that divides the current table size or clamp the last chunk.

**Try it.** Change the chunk size from 16 to 32 to compare progress cadence while keeping the final table unchanged.

<a id="breakable-objects"></a>

## Glass and other breakable objects

[Open the ChucK script](breakable-objects.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/breakable-objects.ck
```

1. Convert impact speed to kinetic energy for the example’s unit mass.
2. Compare the energy with the material threshold and require the object to be intact.
3. On a successful break, clear the intact flag and generate fragment velocities. Later impacts cannot spawn another set of fragments.

**Try it.** Swap the two input speeds and observe that only the stronger impact spawns fragments.

<a id="swimming"></a>

## Swim in liquids

[Open the ChucK script](swimming.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/swimming.ck
```

1. Estimate submerged fraction from the character’s height relative to the water surface.
2. Apply gravity, proportional buoyancy, and immersion-dependent drag. Add a stroke impulse only while submerged.
3. Integrate vertical speed to update height and print both height and submerged fraction.

**Try it.** Disable the stroke impulse and compare the vertical trajectory.

<a id="doors-and-keys"></a>

## Door and key mechanics

[Open the ChucK script](doors-and-keys.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/doors-and-keys.ck
```

1. Store the key count and door state separately. The scripted sequence first attempts to open the door before picking up a key.
2. On a valid interaction, require at least one key and a closed door. Consume one key and open the door together.
3. Preserve the open state so later interactions do not spend additional keys. A full game should check interaction range before invoking this rule.

**Try it.** Start with one key and compare when the door first opens.

<a id="enter-and-exit-vehicles"></a>

## Get on/off vehicles

[Open the ChucK script](enter-and-exit-vehicles.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/enter-and-exit-vehicles.ck
```

1. Track whether the player occupies the seat and which coordinates belong to the vehicle.
2. While seated, feed movement to the vehicle and place the player at the vehicle coordinate.
3. At exit, test a nearby destination and switch control only if it is free. The coordinate test models a blocked exit cell.

**Try it.** Change the blocked coordinate and observe whether the exit attempt succeeds.

<a id="attach-items-to-limbs"></a>

## Attach objects to limbs

[Open the ChucK script](attach-items-to-limbs.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/attach-items-to-limbs.ck
```

1. Define the object position relative to the wrist before applying any world transform.
2. Rotate that local offset with the arm angle. Use sine and cosine to transform the two offset components.
3. Add the rotated offset to the world-space wrist position. The object follows the attachment without updating its local offset.

**Try it.** Set one offset component to zero and compare the resulting positions as the wrist rotates.

<a id="vehicle-physics"></a>

## Vehicle physics in air, on land, and in or on water

[Open the ChucK script](vehicle-physics.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/vehicle-physics.ck
```

1. Choose thrust, resistance, and vertical support coefficients for each medium.
2. Integrate horizontal acceleration from thrust minus drag. For airborne or waterborne modes, also integrate support minus gravity and vertical drag.
3. Use the same time step for all modes. Compare final velocities to see how coefficient choices affect motion.

**Try it.** Raise underwater resistance and compare its final velocity with motion on the surface.

<a id="pushable-objects"></a>

## Movable objects

[Open the ChucK script](pushable-objects.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/pushable-objects.ck
```

1. Calculate the player’s candidate cell and identify whether a crate occupies it.
2. Before committing any movement, check that the crate’s next cell is free.
3. On success, move the crate and player together. On failure, leave both positions unchanged.

**Try it.** Move the wall one cell farther away and count the additional successful pushes.

<a id="stairs"></a>

## Stairs and similar

[Open the ChucK script](stairs.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/stairs.ck
```

1. Represent floor height as a function of horizontal cell position.
2. Before moving to the next cell, compare its height with the current height.
3. Allow steps within the climbable limit and stop at the first one that is too tall.

**Try it.** Increase the limit to permit the last step. Verify the final printed cell and height.

<a id="fixed-step-loop-and-pause"></a>

## Fixed-step game loop and pause

[Open the ChucK script](fixed-step-loop-and-pause.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/fixed-step-loop-and-pause.ck
```

1. Accumulate the elapsed frame time in milliseconds while unpaused.
2. Consume the accumulator in fixed chunks and run exactly one simulation update per chunk. Keep any fractional leftover for the next frame.
3. While paused, still advance ChucK time and draw or print frames, but skip adding that elapsed time to the simulation accumulator.

**Try it.** Increase one frame to 48 milliseconds and compare tick counts when it is paused versus unpaused.

<a id="ladder-climbing"></a>

## Climb (eg, on ladders)

[Open the ChucK script](ladder-climbing.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/ladder-climbing.ck
```

1. Detect an upward command while the character can enter the ladder. In this fixed scene the entry point is the base.
2. While in the climbing state, move using climb speed instead of gravity. Clamp motion at the top.
3. Exit the climbing state when the top is reached. Without an upward command, leave the height unchanged.

**Try it.** Remove upward commands from the middle of the input and observe the character waiting on the ladder.

<a id="ledge-hanging"></a>

## Hang (eg, on edges)

[Open the ChucK script](ledge-hanging.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/ledge-hanging.ck
```

1. Look for the hands crossing the ledge height while falling. In a level, also check lateral reach and body clearance.
2. On a grab, enter the hanging state and place the feet below the ledge by the hand-to-foot distance.
3. While hanging, suspend falling motion. A climb places the feet at the ledge height, while release would re-enter falling state.

**Try it.** Set the previous hand height below the ledge and verify that the crossing no longer triggers.

<a id="ice-gliding"></a>

## Glide (eg, on ice)

[Open the ChucK script](ice-gliding.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/ice-gliding.ck
```

1. Give both surfaces the same initial speed.
2. Use the current speed to advance position each tick, then multiply speed by the surface’s retention factor.
3. Compare total travel after the same number of updates. A factor closer to one preserves momentum for longer.

**Try it.** Give both surfaces the same retention and confirm their travel distances match.

<a id="radar-minimap"></a>

## Radar system (mini map)

[Open the ChucK script](radar-minimap.ck)

```powershell
chuck --silent examples/GameDevelopment/techniques/radar-minimap.ck
```

1. Subtract the player position from each world-space contact to obtain relative coordinates.
2. Compare squared distance with squared radar range. Discard out-of-range points without computing square roots.
3. Translate visible offsets to the radar center and flip the vertical coordinate for screen space.

**Try it.** Move a contact to exactly the radar radius and just beyond it. Inspect the inclusive boundary check.
