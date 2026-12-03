# Genres

Each lesson walks through the runnable example, then proposes a change you can use to test your understanding.

Run commands from the repository root with ChucK 1.5.5.9 on your PATH.

<a id="point-and-click-adventure"></a>

## Point and click adventure

[Open the ChucK script](point-and-click-adventure.ck)

```powershell
chuck --silent examples/GameDevelopment/genres/point-and-click-adventure.ck
```

1. Use the digit string as a list of clicked hotspot IDs. Hotspot 1 supplies a clue, hotspot 2 sets the prism flag, and hotspot 3 queries that flag.
2. Keep the inventory flag outside the input loop so later interactions can read it. Stop processing clicks when opening the exit succeeds.
3. Read the final exit flag. The default sequence visits the clue, collects the item, and opens the greenhouse.

**Try it.** Pass :13 to visit the clue and try the door without collecting the prism. The exit flag should stay at zero.

<a id="one-on-one-fighting"></a>

## One-on-one fighting

[Open the ChucK script](one-on-one-fighting.ck)

```powershell
chuck --silent examples/GameDevelopment/genres/one-on-one-fighting.ck
```

1. Represent each turn as a pair of commands. The player supplies one command and the rival reads from its repeating sequence.
2. Use the same damage function in both directions. A strike is blocked by guard, and a grab scores against guard. Compute both outcomes from the selected commands before moving on.
3. Subtract the damage from both health values and end the loop when either reaches zero. The trace shows each round and both remaining health values.

**Try it.** Pass :gggggg and compare the results with :cccccc. Use the trace to identify when the rival grabs and when it strikes.

<a id="side-scrolling-beat-em-up"></a>

## Side-scrolling beat ’em up

[Open the ChucK script](side-scrolling-beat-em-up.ck)

```powershell
chuck --silent examples/GameDevelopment/genres/side-scrolling-beat-em-up.ck
```

1. Give the player a forward coordinate and a lane. Store one opponent's position and health per lane.
2. Resolve j against the opponent in the current lane and require attack range. Let w and s change lanes independently of forward movement.
3. Clamp forward progress at the gate while either opponent is alive. Open the route as soon as both health values reach zero.

**Try it.** Pass :dddd and observe the gate stop progress. Then run the default sequence and find the attacks that release it.

<a id="brick-breaker"></a>

## Breakout

[Open the ChucK script](brick-breaker.ck)

```powershell
chuck --silent examples/GameDevelopment/genres/brick-breaker.ck
```

1. Store bricks in a row indexed by column. Give the ball a position and a signed velocity on each axis.
2. Reflect the horizontal velocity when the next column is outside the board. When an upward step reaches an occupied brick column, clear the brick and reflect vertically.
3. At the bottom edge, compare the ball column with the digit for that tick. A hit within the paddle width reflects the ball upward, and a miss ends the run.

**Try it.** Pass :0000000000 and compare the number of bricks left and the ball-loss message with the default trace.

<a id="match-three"></a>

## Match 3

[Open the ChucK script](match-three.ck)

```powershell
chuck --silent examples/GameDevelopment/genres/match-three.ck
```

1. Index the board by row times width plus column. Reject out-of-range swaps and require Manhattan distance one.
2. Swap the selected gems and mark all complete horizontal and vertical triples before lifting any gems out. Marking first prevents one removal from hiding a crossing match.
3. Scan columns from the bottom and copy survivors downward. Refill the vacant cells, or undo the swap if the score stayed zero. This small board resolves one round of matches.

**Try it.** Pass :0:1 for a swap that yields zero points. The default swap produces a triple worth three points.

<a id="maze-collection"></a>

## Maze collection game

[Open the ChucK script](maze-collection.ck)

```powershell
chuck --silent examples/GameDevelopment/genres/maze-collection.ck
```

1. Encode walls and passages as characters in a padded grid. Convert each movement command into a candidate cell before changing the player position.
2. Reject wall cells and record the first visit to each passage in a separate collected array. Repeated visits leave the score alone.
3. Advance the guard along its repeating route on each command and compare its cell with the player cell. Stop on contact or once every passage is collected.

**Try it.** Pass :ddaa and follow the repeated cells in the trace. Verify that returning through a passage does not add another point.

<a id="platformer"></a>

## Platform

[Open the ChucK script](platformer.ck)

```powershell
chuck --silent examples/GameDevelopment/genres/platformer.ck
```

1. Track horizontal position, height, vertical velocity, and grounded state. Accept a jump only when grounded, then apply gravity each tick.
2. Treat the floor as present outside the gap. Test whether the character crossed the floor height this tick before snapping back to ground.
3. Allow horizontal movement during the jump and end when the player drops below the level or reaches the goal coordinate.

**Try it.** Replace the default jump command with d, for example :ddddddddddd. Compare the fall with the trajectory of the default run.

<a id="racer"></a>

## Racer

[Open the ChucK script](racer.ck)

```powershell
chuck --silent examples/GameDevelopment/genres/racer.ck
```

1. Keep speed, lateral offset, and forward distance as separate state variables. Clamp acceleration and use a and d to apply lateral input.
2. Compute a bend from progress and make its lateral effect depend on speed. Reduce speed upon leaving the road bounds.
3. Advance distance using the resulting speed and finish once the threshold is reached. The trace reports distance, offset, and speed each tick.

**Try it.** Pass :wwwwwwwwwwww and watch the offset without corrective steering. Reduce the road-width threshold in the code to make the off-road penalty easier to see.

<a id="role-playing-game"></a>

## RPG

[Open the ChucK script](role-playing-game.ck)

```powershell
chuck --silent examples/GameDevelopment/genres/role-playing-game.ck
```

1. Start with player health, enemy health, and a limited potion inventory. Interpret a as attack and p as a healing attempt.
2. Clamp healing at maximum health and consume a potion only when one is available. Apply enemy retaliation only while the enemy remains alive.
3. Stop when either health pool is exhausted. Award experience on the victory path and display the resources remaining at each turn.

**Try it.** Compare :aaaa with the default sequence. Identify which turn benefits from healing and how the missing potion changes the outcome.

<a id="real-time-strategy"></a>

## RTS

[Open the ChucK script](real-time-strategy.ck)

```powershell
chuck --silent examples/GameDevelopment/genres/real-time-strategy.ck
```

1. Advance the economy every tick, including ticks without an order. Keep supplies and trained unit count separate.
2. Treat b as a training order whose cost must be affordable. Treat a as an attack whose damage depends on how many units are ready.
3. Report supplies, squad size, and enemy base health. Advance ChucK time after each update to pace the simulation.

**Try it.** Pass :aaaaaa without training and observe the unchanged base health. Add a training order before the attacks and compare the trace.

<a id="runner"></a>

## Runner

[Open the ChucK script](runner.ck)

```powershell
chuck --silent examples/GameDevelopment/genres/runner.ck
```

1. Advance distance once per tick regardless of input. Store obstacles at known tick indices.
2. At a jump command, give the runner vertical velocity only if already on the ground. Apply gravity and clamp height at zero when landing.
3. When an obstacle is reached, compare its clearance requirement with the current height. A failed check ends the simulated run.

**Try it.** Pass :.......... for a run with no jumps. Compare where it ends with the default sequence.

<a id="scrolling-shooter"></a>

## Shoot ’em up

[Open the ChucK script](scrolling-shooter.ck)

```powershell
chuck --silent examples/GameDevelopment/genres/scrolling-shooter.ck
```

1. Store each enemy's remaining distance in its lane. Clamp left and right movement to the lane indices.
2. Resolve a shot against the live target in the current lane and mark a hit as gone before advancing enemies.
3. Advance each remaining enemy once. Check for collision only in the tick it reaches the player's lane depth.

**Try it.** Pass :....... and observe the collision a fired shot can prevent. Compare points with the default run.

<a id="stealth"></a>

## Stealth

[Open the ChucK script](stealth.ck)

```powershell
chuck --silent examples/GameDevelopment/genres/stealth.ck
```

1. Store patrol positions and facing directions in parallel arrays. Map each tick onto a patrol step.
2. Trace forward from the guard to the range limit. Stop the trace at the wall and raise an alert if it reaches the agent first.
3. Advance the agent on d or wait with a period. Check detection after movement, then check whether the exit has been reached.

**Try it.** Pass :d.ddddd and follow the guard and agent positions leading to the alert. Change a wait into a move to see how timing affects the trace.

<a id="tetrominoes"></a>

## Tetrominoes

[Open the ChucK script](tetrominoes.ck)

```powershell
chuck --silent examples/GameDevelopment/genres/tetrominoes.ck
```

1. Represent the falling piece as four local coordinates. Translate them by the board position and reject the entire move if any cell is invalid.
2. Rotate the L piece in its 3-by-3 box for the optional rotation example. Repeatedly try the next lower row until the piece can move no further.
3. Copy the locked cells into the board. Compact incomplete rows into lower slots and clear the space left at the top.

**Try it.** Compare the default square, which completes a row, with :1:r, which drops a rotated L at another column.

<a id="tower-defense"></a>

## Tower defense

[Open the ChucK script](tower-defense.ck)

```powershell
chuck --silent examples/GameDevelopment/genres/tower-defense.ck
```

1. Spawn enemies at staggered positions on the path. Track health separately and skip enemies already defeated or past the finish.
2. Accept b only if there are credits and a tower slot is available. Each tower scans the ordered enemy list and attacks the first live target within range.
3. Reward kills and count enemies that reach the base. The trace lets you compare the effect of spending credits with the damage prevented.

**Try it.** Pass :........... to see what happens without towers. Compare base breaches with the default sequence.

<a id="tycoon"></a>

## Tycoon

[Open the ChucK script](tycoon.ck)

```powershell
chuck --silent examples/GameDevelopment/genres/tycoon.ck
```

1. Track houses, workplaces, residents, and cash as monthly state. Apply the player's construction decision before updating the economy.
2. Cap residents by housing capacity and employment by job capacity. Compute tax revenue from employed residents and subtract maintenance.
3. Print population, occupied jobs, and the budget after each month. Use the trace to distinguish a cash shortage from a housing or employment bottleneck.

**Try it.** Compare :cccc.... with :clcl.... and see how housing without matching jobs changes income.
