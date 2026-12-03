# Graphics

Each lesson walks through the runnable example, then proposes a change you can use to test your understanding.

Run commands from the repository root with ChucK 1.5.5.9 on your PATH.

Run `New-Item -ItemType Directory -Force build` first in PowerShell. Each command writes the final frame as a PPM P3 image. The printed checksum lets you compare frames without an image viewer.

<a id="destructible-terrain"></a>

## Destroy level’s pixels

[Open the ChucK script](destructible-terrain.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/destructible-terrain.ck:build/destructible-terrain.ppm
```

1. Create a solid flag for each terrain pixel. Index the mask with row times width plus column.
2. Use squared distance from the impact center to clear a circular region without computing square roots.
3. Render only the surviving solid pixels. Collision checks should read the same mask so a character can pass through the hole.

**Try it.** Shift the impact center to the edge of the terrain and check that the crater clips naturally.

<a id="cutscenes"></a>

## Cut scenes

[Open the ChucK script](cutscenes.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/cutscenes.ck:build/cutscenes.ppm
```

1. Split the timeline into blocks of four frames. Use integer division to select the shot and the remainder to find its local time.
2. Associate each shot with a focal position. Convert local time to a brightness ramp and redraw the shot from that state.
3. Yield ChucK time after each frame. Read the console for the whole sequence and save the PPM to inspect the last frame.

**Try it.** Change one shot center and one fade duration. Keep the shot index within the centers array.

<a id="pause-overlay"></a>

## Pause game

[Open the ChucK script](pause-overlay.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/pause-overlay.ck:build/pause-overlay.ppm
```

1. Store the simulation position separately from the frame index. Decide whether each frame should be paused before updating the position.
2. Advance the position only for unpaused frames. Use frame parity to pulse the overlay even when simulation state is frozen.
3. Draw the scene every frame and advance wall-clock time in both states. Compare the position values across the pause interval.

**Try it.** Move the pause interval to the end of the run and export the final frame to see the overlay.

<a id="replay-actions"></a>

## Replay last actions

[Open the ChucK script](replay-actions.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/replay-actions.ck:build/replay-actions.ppm
```

1. Allocate a ring for actions and a second ring for the state just before each action. Use the input index modulo ring capacity as the write slot.
2. After recording, locate the oldest retained entry. Use its saved state as the start of playback rather than resetting to the initial game state.
3. Reapply the retained actions in chronological order. Compare replayed and live state at the end and draw the intermediate replay positions.

**Try it.** Change a late action and verify the equality still holds. If you also change capacity, update both rings and the replay loop together.

<a id="per-pixel-lighting"></a>

## Per-pixel lighting

[Open the ChucK script](per-pixel-lighting.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/per-pixel-lighting.ck:build/per-pixel-lighting.ppm
```

1. Map each image pixel onto the projected unit sphere and reject pixels outside its silhouette.
2. Reconstruct the normal's forward component from the sphere equation. Take the dot product with the light direction and clamp negative values to zero.
3. Mix in a small ambient term and multiply the material color by the resulting intensity.

**Try it.** Reverse the horizontal component of the light vector and compare the side of the sphere that becomes brighter.

<a id="radiosity"></a>

## Radiosity

[Open the ChucK script](radiosity.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/radiosity.ck:build/radiosity.ppm
```

1. Assign each surface an albedo and a row of fixed form factors describing how much outgoing energy reaches every other surface.
2. At each bounce, gather the previous iteration's outgoing energy into a fresh buffer. Multiply incoming energy by the receiving surface's albedo.
3. Accumulate the new contribution in the displayed total, then use it as the next outgoing energy. Keep current and next values separate during each transfer.

**Try it.** Set the middle surface albedo to zero and compare the final strip and the other surfaces' energy values.

<a id="shadow-volumes"></a>

## Shadow volume

[Open the ChucK script](shadow-volumes.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/shadow-volumes.ck:build/shadow-volumes.ppm
```

1. Identify the two silhouette endpoints in the 2D section and extend their edges away from the light.
2. Evaluate the sign of the edge function for each pixel. Classify it as in shadow when it lies between the edges and behind the caster.
3. Draw lit and shadowed pixels with separate colors. In a 3D renderer, extrude silhouette edges into faces and use stencil counting to classify visible fragments.

**Try it.** Move one of the far endpoints and compare the shape and width of the shadow.

<a id="multitexturing"></a>

## Multi-texturing

[Open the ChucK script](multitexturing.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/multitexturing.ck:build/multitexturing.ppm
```

1. Build a checkerboard as a base material and evaluate a sine wave as a second procedural pattern.
2. Compute a mask that increases from left to right. Multiply one texture by the mask and the other by its complement.
3. Add the weighted colors. Inspect a row to see the checkerboard gradually give way to the wave pattern.

**Try it.** Change the sine frequency or reverse the mask and check that the base and overlay can change independently.

<a id="bump-mapping"></a>

## Bumpmapping

[Open the ChucK script](bump-mapping.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/bump-mapping.ck:build/bump-mapping.ppm
```

1. Define a sampleable height function. Read neighboring heights on each axis and calculate central differences.
2. Interpret the derivatives as a local slope and combine them with a forward normal component. Account for the new normal's length when computing the lighting.
3. Shade the pixel using that diffuse term while retaining the original surface geometry.

**Try it.** Set the height amplitude to zero. The apparent relief should disappear while the image bounds stay the same.

<a id="mipmapping"></a>

## Mipmapping

[Open the ChucK script](mipmapping.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/mipmapping.ck:build/mipmapping.ppm
```

1. Initialize the highest-resolution texture with a fine checker. Draw a strip using the current level.
2. Average each 2-by-2 texel block into one sample. Halve the level width and repeat until the texture has one texel.
3. Compare strips to see how averaging removes high frequencies. A renderer usually chooses between these levels based on the projected texel size.

**Try it.** Try unequal colors for the two checker squares. Predict the last level's color from their average.

<a id="projected-textures"></a>

## Projected textures

[Open the ChucK script](projected-textures.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/projected-textures.ck:build/projected-textures.ppm
```

1. Estimate each surface point's depth relative to the projector. Offset the projected coordinates to place its optical center.
2. Divide the two coordinates by depth and shift them into the texture's unit square.
3. Apply the checker only within the projection bounds. Pixels outside that square retain the base surface color.

**Try it.** Change the depth gradient and observe how the checker stretches across the surface.

<a id="render-to-texture"></a>

## Render-to-texture

[Open the ChucK script](render-to-texture.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/render-to-texture.ck:build/render-to-texture.ppm
```

1. Allocate an independent RGB buffer and draw a disk and line into it.
2. In the on-screen pass, map output coordinates back to texels in the off-screen buffer. Use integer division to magnify the first sample.
3. Read the same source with reversed horizontal coordinates for the second output and tint it before storage.

**Try it.** Modify the off-screen line once and confirm that both copies change in the final image.

<a id="bitmap-fonts"></a>

## Fonts

[Open the ChucK script](bitmap-fonts.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/bitmap-fonts.ck:build/bitmap-fonts.ppm
```

1. Encode each glyph as a bit mask in row-major order. Select a bit by converting its column and row into a shift.
2. Draw a small rectangle for each set bit. Use a constant pixel scale to make the tiny glyph visible.
3. Advance the glyph origin by a fixed spacing. Keep the mask layout independent of output position and scale.

**Try it.** Change one mask, then render the new glyph. Use a three-by-three paper grid to predict the result.

<a id="graphical-ui"></a>

## GUI

[Open the ChucK script](graphical-ui.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/graphical-ui.ck:build/graphical-ui.ppm
```

1. Define the button rectangle once and use it for both drawing and point inclusion tests.
2. Record whether the button was pressed inside the rectangle. Check the transition from pressed to released to determine when to activate.
3. Toggle the persistent button state only for a valid release and render the cursor over the result.

**Try it.** Move the last pointer sample outside the rectangle and observe that the release no longer toggles the button.

<a id="spatial-trees"></a>

## Octrees/Quadtrees

[Open the ChucK script](spatial-trees.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/spatial-trees.ck:build/spatial-trees.ppm
```

1. Use comparisons with plane midpoints to compute a quadrant index. Add the depth split as a third bit to obtain the octant index.
2. Select the quadrant covering the query, then apply exact coordinate bounds to its candidates. For the 3D query, also require the matching octant and depth bound.
3. Print the candidate IDs and color the matching points. This one-level example illustrates the filter a recursive traversal repeats at each node.

**Try it.** Move a point across the depth split while leaving X and Y fixed. Compare the quadtree result with the octree result.

<a id="inverse-kinematics"></a>

## IK

[Open the ChucK script](inverse-kinematics.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/inverse-kinematics.ck:build/inverse-kinematics.ppm
```

1. Compute the vector from the root to the target. Clamp its length to the interval permitted by the two link lengths.
2. Use the law of cosines to recover the elbow angle. Subtract the elbow-dependent offset from the target direction to get the shoulder angle.
3. Reconstruct endpoints with sine and cosine and draw both links alongside the target marker.

**Try it.** Move the target beyond reach. The arm should straighten toward it without producing nonfinite angles.

<a id="skeletal-animation"></a>

## Skeletal animation

[Open the ChucK script](skeletal-animation.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/skeletal-animation.ck:build/skeletal-animation.ppm
```

1. Represent each sample as a local shoulder angle and a child angle relative to the shoulder.
2. Start the child at the shoulder link's endpoint. Add the parent's angle to obtain the child's orientation in world space.
3. Draw several pose samples side by side so the parent and child motion can be compared.

**Try it.** Change only the relative child angle. Verify that the shoulder segment stays in place for each sample.

<a id="animation-blending"></a>

## Animation blending

[Open the ChucK script](animation-blending.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/animation-blending.ck:build/animation-blending.ppm
```

1. Store two poses as arrays in the same bone order. Choose blend weights from zero through one.
2. Interpolate both local angles independently. Accumulate parent orientation only after blending the child's local angle.
3. Rebuild the chain from the blended pose and draw the results from pose A through pose B. The example uses angles that need no wrap handling.

**Try it.** Set both pose arrays to the same values. Every sample should have the same silhouette at its own origin.

<a id="mesh-skinning"></a>

## Mesh skinning

[Open the ChucK script](mesh-skinning.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/mesh-skinning.ck:build/mesh-skinning.ppm
```

1. Assign a weight to each strip vertex based on its location. The second transform receives the complementary weight.
2. Evaluate the original position and the position after rotating about the joint. Compute their weighted sum.
3. Plot the deformed rows to show how neighboring vertices blend smoothly between the two transforms.

**Try it.** Replace the gradual weights with a binary step and compare the hard bend with the smooth deformation.

<a id="tessellation"></a>

## Tessellation

[Open the ChucK script](tessellation.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/tessellation.ck:build/tessellation.ppm
```

1. Lay out samples across a regular grid in parameter space. Evaluate the deformed height at every grid corner.
2. Split each quad along the same diagonal. Draw boundary and diagonal edges from the evaluated corner positions.
3. Interpret the output as a mesh wireframe. Increasing sample density gives smaller triangles that follow the surface more closely.

**Try it.** Reduce the grid step consistently on both axes and compare the resolution of the wave.

<a id="splines-and-patches"></a>

## Splines/Patches

[Open the ChucK script](splines-and-patches.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/splines-and-patches.ck:build/splines-and-patches.ppm
```

1. Evaluate the four cubic Bezier basis weights for each sampled U and V.
2. Multiply one U weight by one V weight for each control point. The example raises the four central controls and leaves the rest on the base plane.
3. Sum the weighted heights and draw selected parameter lines. Endpoints are controlled by the outermost points as the basis weights converge at each boundary.

**Try it.** Increase one interior control's contribution and compare the patch on either side of the center.

<a id="terrain"></a>

## Terrains

[Open the ChucK script](terrain.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/terrain.ck:build/terrain.ppm
```

1. Add sine and cosine waves with distinct frequencies to obtain an elevation field over X and depth.
2. Sample successive depth rows and turn height into a vertical screen offset. Offset each depth row to expose the terrain profile.
3. Choose color from elevation and depth so crests stand out. The output shows sampled ridges as a simple terrain preview.

**Try it.** Reduce the low-frequency amplitude and observe how the broad terrain shape changes while smaller ridges remain.

<a id="environment-mapping"></a>

## Environment mapping

[Open the ChucK script](environment-mapping.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/environment-mapping.ck:build/environment-mapping.ppm
```

1. Reconstruct a sphere normal for each visible pixel and reflect the view vector around it.
2. Use the reflected direction to select a synthetic sky or ground color. Vary ground color with direction to make the reflection easier to see.
3. Write the selected color onto the sphere. The scene color depends on reflection direction rather than screen position alone.

**Try it.** Change the sky and ground colors and observe how their boundary curves across the sphere.

<a id="lens-flares"></a>

## Lens flares

[Open the ChucK script](lens-flares.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/lens-flares.ck:build/lens-flares.ppm
```

1. Choose a bright source and the screen center. Lay out flare elements at several fractions along the connecting line.
2. Vary each element's radius and tint. Multiply intensity by a visibility factor representing occlusion.
3. Draw the elements in screen space, independent of the scene geometry.

**Try it.** Set visibility to zero, then try moving the source toward the center and compare element spacing.

<a id="billboards"></a>

## Billboards

[Open the ChucK script](billboards.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/billboards.ck:build/billboards.ppm
```

1. Build orthogonal right, up, and forward camera vectors. Place each billboard center in that coordinate system.
2. Offset each center by signed right and up vectors to construct its four world-space corners.
3. Project each corner with camera-space dot products and perspective division. Compare how distant quads keep their orientation while shrinking.

**Try it.** Change the depth of one quad and compare its apparent size. Changing camera yaw in this scene rotates the camera-relative placement as well.

<a id="particles"></a>

## Particles

[Open the ChucK script](particles.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/particles.ck:build/particles.ppm
```

1. Give each particle an angle, lifetime, and sample age. Reject particles whose sample age reaches their lifetime.
2. Calculate X and Y motion from the emission direction. Add an acceleration term to bend the vertical path.
3. Fade intensity based on the fraction of lifetime elapsed and draw only active particles.

**Try it.** Increase lifetimes and inspect which additional particles appear. Increase downward acceleration to exaggerate the curve.

<a id="motion-blur"></a>

## Motion blur

[Open the ChucK script](motion-blur.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/motion-blur.ck:build/motion-blur.ppm
```

1. Choose several equally spaced object positions during a simulated exposure interval.
2. For every output pixel, count how many positions cover it. Divide the count by the sample count to estimate its exposure.
3. Blend the moving disk with the background using the exposure fraction. The disk leaves a trail along its path.

**Try it.** Reduce the spacing between successive disk positions and compare the trail length.

<a id="fog"></a>

## Fog

[Open the ChucK script](fog.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/fog.ck:build/fog.ppm
```

1. Associate each vertical strip with increasing distance. Compute the fraction of original light that survives through that distance.
2. Blend object and fog colors with complementary weights. Use an exponential falloff to reduce visibility with distance.
3. Draw each strip and inspect the color trend from near to far.

**Try it.** Double the extinction coefficient and compare where the original color gives way to the fog color.

<a id="mirrors"></a>

## Mirror

[Open the ChucK script](mirrors.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/mirrors.ck:build/mirrors.ppm
```

1. Draw the original objects above the mirror line and fill the lower half with the mirror's base color.
2. For each pixel inside the mirror bounds, reflect its vertical coordinate into the source area.
3. Blend the reflected sample with the mirror tint. Clip sampling to the mirror rectangle so nearby floor pixels remain unchanged.

**Try it.** Narrow the mirror's X range and compare which parts of the scene remain visible in the reflection.

<a id="day-night-sky"></a>

## Sky (sun/moon, day/night)

[Open the ChucK script](day-night-sky.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/day-night-sky.ck:build/day-night-sky.ppm
```

1. Compute solar elevation from a periodic time-of-day value. Use its positive part to set daylight intensity.
2. Interpolate the sky color by altitude in the frame and daylight intensity. Draw a sun above the daytime horizon or a moon during the night.
3. Render the procedural sky as a single frame for the configured time.

**Try it.** Set the time to 0.1 and compare it with the default. Inspect the change in both the gradient and the object shown.

<a id="water-waves"></a>

## Water (fluids in general)

[Open the ChucK script](water-waves.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/water-waves.ck:build/water-waves.ppm
```

1. Add two traveling waves with different frequencies and phases to get a surface height at every column.
2. Evaluate the derivative with respect to X. Use the local slope to vary the water color along the surface.
3. Fill below the surface and add a brighter crest line. Varying time advances the wave phases without changing the horizontal samples.

**Try it.** Increase the time parameter and export a second frame. Compare the crest locations with the first image.

<a id="fire"></a>

## Fire

[Open the ChucK script](fire.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/fire.ck:build/fire.ppm
```

1. Seed the bottom of a heat grid with a varying heat source each frame.
2. For every other row, average samples from the row below and subtract a cooling term. Update from top to bottom so the lower row still contains the prior heat.
3. Convert heat into red, green, and blue using different response curves. This makes the hottest pixels brighter and less saturated.

**Try it.** Increase the cooling term and compare flame height and warm colors.

<a id="explosions"></a>

## Explosions

[Open the ChucK script](explosions.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/explosions.ck:build/explosions.ppm
```

1. Emit fragments at evenly spaced angles and give them different initial speeds.
2. Integrate motion for several samples per fragment. Multiply speed by a drag coefficient and add increasing vertical displacement.
3. Draw each trail sample with falling intensity and add a bright center flash.

**Try it.** Lower the drag multiplier and compare the shorter trails with the default result.

<a id="decals"></a>

## Decals

[Open the ChucK script](decals.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/decals.ck:build/decals.ppm
```

1. Fill a background surface and map pixel offsets into the decal's local coordinates.
2. Use a distance-based opacity mask to create a soft edge. Outside the mask, the surface receives zero decal opacity.
3. Composite the stamp color over the existing surface using opacity and its complement.

**Try it.** Increase the horizontal radius and compare how the decal stretches without changing the background.

<a id="weather"></a>

## Weather (snow, rain, clouds, wind)

[Open the ChucK script](weather.ck)

```powershell
chuck --silent examples/GameDevelopment/graphics/weather.ck:build/weather.ppm
```

1. Draw clouds first so precipitation appears in front. Distribute rain and snow pixels deterministically from the particle index.
2. Render rain as streaks whose diagonal represents wind. Draw snow as slower, smaller drifting flakes.
3. Keep these effects separate so their directions, shapes, and density can be tuned independently.

**Try it.** Change the rain's horizontal streak displacement and compare the apparent wind direction.
