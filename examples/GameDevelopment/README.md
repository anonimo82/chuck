# Game Development with ChucK

The [GameDev tutorial index](../GameDev/index.html) covers the five source lists and opens the standalone HTML lessons and their runnable ChucK examples.

These 91 tutorials cover the three topic lists. Each topic has a step-by-step guide and a runnable example with preset inputs. Run it once to see what happens, then change the indicated values and run it again.

## Quick start

Run these commands from the repository root with ChucK 1.5.5.9 on your PATH.

```powershell
chuck --silent examples/GameDevelopment/genres/point-and-click-adventure.ck
chuck --silent examples/GameDevelopment/genres/point-and-click-adventure.ck:13
chuck --silent examples/GameDevelopment/techniques/variable-height-jump.ck
New-Item -ItemType Directory -Force build
chuck --silent examples/GameDevelopment/graphics/per-pixel-lighting.ck:build/sphere.ppm
```

- **Genres.** Console prototypes run a sequence of actions. In the first adventure, collecting the prism unlocks the exit. With `:13`, the portal stays closed. Each script's comments describe the arguments it accepts.
- **Graphics.** The scripts render 64 × 48 RGB images in memory. Pass a relative path to save the final frame as a PPM P3 file. Without an argument, the scripts print the dimensions and checksum. The examples use CPU rasterization, procedural scenes, and simplified models. The shadow volume is a 2D cross section, radiosity uses fixed form factors, and water uses a wave model.
- **Programming techniques.** Console traces show state transitions driven by repeatable inputs. Use the same input sequences to feed controller events into the game logic. For keyboard input, call `Hid.openKeyboard()`, wait for events on `Hid`, and pass state derived from `HidMsg` messages into the simulation. Keep advancing `now` in the fixed-step loop.

The examples use ChucK and the shared RGB buffer in [PixelCanvas.ck](support/PixelCanvas.ck). The code generates all images. Windows verification runs every tutorial and checks the PPM output of all 35 graphics examples.

## Genres (16)

[Read the genres guide](genres/README.md)

| Topic | Step-by-step guide | ChucK code |
| --- | --- | --- |
| Point and click adventure | [Guide](genres/README.md#point-and-click-adventure) | [Code](genres/point-and-click-adventure.ck) |
| One-on-one fighting | [Guide](genres/README.md#one-on-one-fighting) | [Code](genres/one-on-one-fighting.ck) |
| Side-scrolling beat ’em up | [Guide](genres/README.md#side-scrolling-beat-em-up) | [Code](genres/side-scrolling-beat-em-up.ck) |
| Breakout | [Guide](genres/README.md#brick-breaker) | [Code](genres/brick-breaker.ck) |
| Match 3 | [Guide](genres/README.md#match-three) | [Code](genres/match-three.ck) |
| Maze collection game | [Guide](genres/README.md#maze-collection) | [Code](genres/maze-collection.ck) |
| Platform | [Guide](genres/README.md#platformer) | [Code](genres/platformer.ck) |
| Racer | [Guide](genres/README.md#racer) | [Code](genres/racer.ck) |
| RPG | [Guide](genres/README.md#role-playing-game) | [Code](genres/role-playing-game.ck) |
| RTS | [Guide](genres/README.md#real-time-strategy) | [Code](genres/real-time-strategy.ck) |
| Runner | [Guide](genres/README.md#runner) | [Code](genres/runner.ck) |
| Shoot ’em up | [Guide](genres/README.md#scrolling-shooter) | [Code](genres/scrolling-shooter.ck) |
| Stealth | [Guide](genres/README.md#stealth) | [Code](genres/stealth.ck) |
| Tetrominoes | [Guide](genres/README.md#tetrominoes) | [Code](genres/tetrominoes.ck) |
| Tower defense | [Guide](genres/README.md#tower-defense) | [Code](genres/tower-defense.ck) |
| Tycoon | [Guide](genres/README.md#tycoon) | [Code](genres/tycoon.ck) |

[Source topic list](https://docs.google.com/document/d/1mEM2m5GoTc1KPWfBa7soTrVU3cZmM6I3/edit)

## Graphics (35)

[Read the graphics guide](graphics/README.md)

| Topic | Step-by-step guide | ChucK code |
| --- | --- | --- |
| Destroy level’s pixels | [Guide](graphics/README.md#destructible-terrain) | [Code](graphics/destructible-terrain.ck) |
| Cut scenes | [Guide](graphics/README.md#cutscenes) | [Code](graphics/cutscenes.ck) |
| Pause game | [Guide](graphics/README.md#pause-overlay) | [Code](graphics/pause-overlay.ck) |
| Replay last actions | [Guide](graphics/README.md#replay-actions) | [Code](graphics/replay-actions.ck) |
| Per-pixel lighting | [Guide](graphics/README.md#per-pixel-lighting) | [Code](graphics/per-pixel-lighting.ck) |
| Radiosity | [Guide](graphics/README.md#radiosity) | [Code](graphics/radiosity.ck) |
| Shadow volume | [Guide](graphics/README.md#shadow-volumes) | [Code](graphics/shadow-volumes.ck) |
| Multi-texturing | [Guide](graphics/README.md#multitexturing) | [Code](graphics/multitexturing.ck) |
| Bumpmapping | [Guide](graphics/README.md#bump-mapping) | [Code](graphics/bump-mapping.ck) |
| Mipmapping | [Guide](graphics/README.md#mipmapping) | [Code](graphics/mipmapping.ck) |
| Projected textures | [Guide](graphics/README.md#projected-textures) | [Code](graphics/projected-textures.ck) |
| Render-to-texture | [Guide](graphics/README.md#render-to-texture) | [Code](graphics/render-to-texture.ck) |
| Fonts | [Guide](graphics/README.md#bitmap-fonts) | [Code](graphics/bitmap-fonts.ck) |
| GUI | [Guide](graphics/README.md#graphical-ui) | [Code](graphics/graphical-ui.ck) |
| Octrees/Quadtrees | [Guide](graphics/README.md#spatial-trees) | [Code](graphics/spatial-trees.ck) |
| IK | [Guide](graphics/README.md#inverse-kinematics) | [Code](graphics/inverse-kinematics.ck) |
| Skeletal animation | [Guide](graphics/README.md#skeletal-animation) | [Code](graphics/skeletal-animation.ck) |
| Animation blending | [Guide](graphics/README.md#animation-blending) | [Code](graphics/animation-blending.ck) |
| Mesh skinning | [Guide](graphics/README.md#mesh-skinning) | [Code](graphics/mesh-skinning.ck) |
| Tessellation | [Guide](graphics/README.md#tessellation) | [Code](graphics/tessellation.ck) |
| Splines/Patches | [Guide](graphics/README.md#splines-and-patches) | [Code](graphics/splines-and-patches.ck) |
| Terrains | [Guide](graphics/README.md#terrain) | [Code](graphics/terrain.ck) |
| Environment mapping | [Guide](graphics/README.md#environment-mapping) | [Code](graphics/environment-mapping.ck) |
| Lens flares | [Guide](graphics/README.md#lens-flares) | [Code](graphics/lens-flares.ck) |
| Billboards | [Guide](graphics/README.md#billboards) | [Code](graphics/billboards.ck) |
| Particles | [Guide](graphics/README.md#particles) | [Code](graphics/particles.ck) |
| Motion blur | [Guide](graphics/README.md#motion-blur) | [Code](graphics/motion-blur.ck) |
| Fog | [Guide](graphics/README.md#fog) | [Code](graphics/fog.ck) |
| Mirror | [Guide](graphics/README.md#mirrors) | [Code](graphics/mirrors.ck) |
| Sky (sun/moon, day/night) | [Guide](graphics/README.md#day-night-sky) | [Code](graphics/day-night-sky.ck) |
| Water (fluids in general) | [Guide](graphics/README.md#water-waves) | [Code](graphics/water-waves.ck) |
| Fire | [Guide](graphics/README.md#fire) | [Code](graphics/fire.ck) |
| Explosions | [Guide](graphics/README.md#explosions) | [Code](graphics/explosions.ck) |
| Decals | [Guide](graphics/README.md#decals) | [Code](graphics/decals.ck) |
| Weather (snow, rain, clouds, wind) | [Guide](graphics/README.md#weather) | [Code](graphics/weather.ck) |

[Source topic list](https://docs.google.com/document/d/1a9xBMZHhgUjAH5Ib6W_plnshNs6Ktx7n/edit)

## Programming Techniques (40)

[Read the programming techniques guide](techniques/README.md)

| Topic | Step-by-step guide | ChucK code |
| --- | --- | --- |
| Hold scrolling until actions are performed | [Guide](techniques/README.md#scroll-gates) | [Code](techniques/scroll-gates.ck) |
| Switch level | [Guide](techniques/README.md#level-transitions) | [Code](techniques/level-transitions.ck) |
| Detect controller button combinations | [Guide](techniques/README.md#input-combos) | [Code](techniques/input-combos.ck) |
| Select a player avatar | [Guide](techniques/README.md#avatar-selection) | [Code](techniques/avatar-selection.ck) |
| Charge an energy bar with repeated presses | [Guide](techniques/README.md#energy-from-repeated-presses) | [Code](techniques/energy-from-repeated-presses.ck) |
| Animate a transfer between counters | [Guide](techniques/README.md#animated-counter-transfer) | [Code](techniques/animated-counter-transfer.ck) |
| Track race position and detect wrong-way travel | [Guide](techniques/README.md#race-position-and-direction) | [Code](techniques/race-position-and-direction.ck) |
| Show the targeted enemy’s health | [Guide](techniques/README.md#target-health-display) | [Code](techniques/target-health-display.ck) |
| Resolve a shot with a line segment and impact particles | [Guide](techniques/README.md#segment-shots) | [Code](techniques/segment-shots.ck) |
| Manage moving platforms | [Guide](techniques/README.md#moving-platforms) | [Code](techniques/moving-platforms.ck) |
| Play a gameplay demo | [Guide](techniques/README.md#demo-mode) | [Code](techniques/demo-mode.ck) |
| Detect goals and dunks | [Guide](techniques/README.md#sports-scoring) | [Code](techniques/sports-scoring.ck) |
| Restore state and respawn at a checkpoint | [Guide](techniques/README.md#checkpoints) | [Code](techniques/checkpoints.ck) |
| Rock, paper, scissors matchup rules | [Guide](techniques/README.md#rock-paper-scissors) | [Code](techniques/rock-paper-scissors.ck) |
| Remap keyboard controls | [Guide](techniques/README.md#remappable-controls) | [Code](techniques/remappable-controls.ck) |
| One-way scrolling | [Guide](techniques/README.md#one-way-scrolling) | [Code](techniques/one-way-scrolling.ck) |
| Detect a landing on an object | [Guide](techniques/README.md#land-on-platforms) | [Code](techniques/land-on-platforms.ck) |
| Detect a hit from below | [Guide](techniques/README.md#hit-platform-from-below) | [Code](techniques/hit-platform-from-below.ck) |
| Apply a smart bomb to visible enemies | [Guide](techniques/README.md#screen-clearing-bombs) | [Code](techniques/screen-clearing-bombs.ck) |
| Scrolling one screen at a time | [Guide](techniques/README.md#room-by-room-scrolling) | [Code](techniques/room-by-room-scrolling.ck) |
| Fall off-screen while the camera remains fixed | [Guide](techniques/README.md#offscreen-death-fall) | [Code](techniques/offscreen-death-fall.ck) |
| Carry and drop an object | [Guide](techniques/README.md#carry-and-drop) | [Code](techniques/carry-and-drop.ck) |
| Change projectile shapes | [Guide](techniques/README.md#projectile-shapes) | [Code](techniques/projectile-shapes.ck) |
| Steer a homing projectile | [Guide](techniques/README.md#homing-projectiles) | [Code](techniques/homing-projectiles.ck) |
| Implement variable-height jumping | [Guide](techniques/README.md#variable-height-jump) | [Code](techniques/variable-height-jump.ck) |
| Manage high scores | [Guide](techniques/README.md#high-scores) | [Code](techniques/high-scores.ck) |
| Manage resource loading, with a loading screen | [Guide](techniques/README.md#loading-progress) | [Code](techniques/loading-progress.ck) |
| Glass and other breakable objects | [Guide](techniques/README.md#breakable-objects) | [Code](techniques/breakable-objects.ck) |
| Swim in liquids | [Guide](techniques/README.md#swimming) | [Code](techniques/swimming.ck) |
| Door and key mechanics | [Guide](techniques/README.md#doors-and-keys) | [Code](techniques/doors-and-keys.ck) |
| Get on/off vehicles | [Guide](techniques/README.md#enter-and-exit-vehicles) | [Code](techniques/enter-and-exit-vehicles.ck) |
| Attach objects to limbs | [Guide](techniques/README.md#attach-items-to-limbs) | [Code](techniques/attach-items-to-limbs.ck) |
| Vehicle physics in air, on land, and in or on water | [Guide](techniques/README.md#vehicle-physics) | [Code](techniques/vehicle-physics.ck) |
| Movable objects | [Guide](techniques/README.md#pushable-objects) | [Code](techniques/pushable-objects.ck) |
| Stairs and similar | [Guide](techniques/README.md#stairs) | [Code](techniques/stairs.ck) |
| Fixed-step game loop and pause | [Guide](techniques/README.md#fixed-step-loop-and-pause) | [Code](techniques/fixed-step-loop-and-pause.ck) |
| Climb (eg, on ladders) | [Guide](techniques/README.md#ladder-climbing) | [Code](techniques/ladder-climbing.ck) |
| Hang (eg, on edges) | [Guide](techniques/README.md#ledge-hanging) | [Code](techniques/ledge-hanging.ck) |
| Glide (eg, on ice) | [Guide](techniques/README.md#ice-gliding) | [Code](techniques/ice-gliding.ck) |
| Radar system (mini map) | [Guide](techniques/README.md#radar-minimap) | [Code](techniques/radar-minimap.ck) |

[Source topic list](https://docs.google.com/document/d/1scx1Gzaikml3MhxrUvSc1x2nS9SEJKna/edit)
