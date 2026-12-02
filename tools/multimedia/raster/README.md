# RasterIO (experimental)

Optional native Chugin using ImageMagick MagickWand, called directly from ChucK. No changes to the VM or existing classes. Requires ChucK DLL API 10.2 and a C++17 compiler.

On Debian/Ubuntu install build-essential, pkg-config and libmagickwand-dev. On macOS install imagemagick and pkg-config using Homebrew. Build from this directory with make. Windows build is not yet provided.

Run with a matching ChucK binary:

    chuck --chugin-path:. example.ck:input.jpg:output.png

API:

- RasterIO.width(string path): first image width, or -1 on error.
- RasterIO.height(string path): first image height, or -1 on error.
- RasterIO.convert(string source, string destination): 1 on success, 0 on failure. Destination must not exist.

Allowed extensions: PNG, JPG/JPEG, BMP, TIFF/TIF, WebP, GIF, TGA. Actual codec availability depends on ImageMagick build and security policy. Only the first frame is exported; animated GIF, multi-page TIFF and metadata preservation are not guaranteed. Use trusted local inputs, and configure ImageMagick resource limits. Operations are synchronous and must not be used in real-time audio processing. Pixel arrays and ChuGL texture integration are not yet implemented.

Smoke test: use a known 2x3 PNG fixture, verify width and height, convert to BMP, verify dimensions again, verify attempting to overwrite the BMP fails. Compile and run checks are pending.

### Keyframed raster animation

```chuck
@import "RasterIO";
<<< RasterIO.animate("input.png","animation.tsv","frame",120,30) >>>;
```

Writes frame000000.png through frame000119.png at 30 FPS. All frames keep the source dimensions. The shared keyframe engine samples each curve at frame index / FPS. Manifest rows are parameter, time in seconds, value, outgoing interpolation, for example:

```text
red 0 1 linear
red 4 0.5 smooth
opacity 0 1 linear
opacity 4 0 linear
brightness 0 0 linear
brightness 4 0.2 linear
```

Optional parameters: red/green/blue multipliers [0,4] (default 1), opacity multiplier [0,1] (default 1), brightness additive offset [-1,1] (default 0). At least one curve required. RGB is converted to sRGB 8-bit, multiplied and offset, clamped and rounded; alpha is multiplied separately. No geometric animation or animated GIF output yet. Up to 10000 frames, 1–120 FPS, source up to 8192 per axis and 16 megapixels. Existing outputs are never overwritten; newly created frames are removed on failure. No extra libraries. Nine new smoke checks and independent FFmpeg RGBA comparisons await execution.

## Persistent RasterImage

```chuck
@import "RasterIO";
RasterImage image;
if(image.load("input.png")) {
    0.5 => image.opacity;
    1.2 => image.red;
    <<< image.save("output.png") >>>;
}
```

An image is decoded once and held as straight-alpha sRGB RGBA8 pixels. Each object owns independent data and controls. Methods: load(path), save(path), loaded(), width(), height(), clear(), reset(). Width/height are zero when unloaded. load returns 1 on success and resets controls; a failed load leaves the object unchanged. clear releases pixels and resets controls. reset restores controls without reloading. red(), green(), blue(), opacity(), brightness() are getters and accept a float argument as setters (also usable with ChucK's chuck operator). Ranges and defaults match RasterIO.animate. Invalid setters return NaN without changing the old value. save applies current controls to the original pixels, not the previous output, and uses exclusive file creation. All existing raster output extensions are recognized; lossy formats and formats without alpha may lose precision/transparency. PNG is recommended for exact RGBA output. Source metadata is not retained. Source image limits: 8192 per axis, 16 megapixels. Loading/saving is offline, not real-time audio safe.

```chuck
@import "RasterIO";
@import "KeyframeIO";
RasterImage image;
KeyframeCurve gain;
image.load("input.png");
gain.add(0.0, 1.0, "linear");
gain.add(2.0, 2.0, "smooth");
gain.valueAt(1.0) => image.red;
image.save("frame.png");
```

RasterImage has no knowledge of curves; it accepts ordinary numbers. The legacy RasterIO.animate uses the same rendering helper. Thirty-three new object and integration smoke checks plus independent RGBA comparisons await execution.

## In-memory drawing and editing

RasterImage.fill(r,g,b,a), fillRect(x,y,w,h,r,g,b,a), line(x,y,x2,y2,r,g,b,a), and fillCircle(x,y,radius,r,g,b,a) replace raw RGBA8 pixels. Coordinates use a top-left origin; rectangle and line endpoints must fit; circles are clipped to the canvas, with center inside. Drawing is non-antialiased. crop(x,y,w,h) extracts an in-bounds rectangle and resize(w,h) uses nearest-neighbor sampling. Both are transactional, preserve numeric controls and existing image bounds. composite(x,y,w,h,int[] pixels,float opacity) performs straight-alpha source-over blending with clipping, row-major RGBA8, opacity [0,1]. It validates all source values before writing. Compositing uses raw destination pixels; existing color controls apply afterward on export/save. All methods return 1 on success and 0 for invalid input. No extra dependencies or temporary files. 37 new smoke checks plus independent RGB assertions; Windows execution pending.

## Raster-to-audio sonification

exportAudioSamples(channels,float[] samples) maps each pixel to one PCM frame in row-major order (left to right, top to bottom). Mono uses weighted sRGB components (0.2126 R + 0.7152 G + 0.0722 B); stereo uses (R+G)/2 and (B+G)/2 respectively. Components are normalized to [0,1], mapped to [-1,1] and multiplied by processed alpha, so transparent pixels are silent. Current RGBA controls apply with the same rounding as exportPixels. Exact preallocated size width*height*channels, channels 1 or 2 only. Failure leaves output unchanged; source is not modified. Feed the resulting samples to AudioBuffer.importSamples(rate,channels,samples). Rate is chosen by the caller, with one frame per pixel. This is direct sonification, not recovery of original audio from a waveform or spectrogram. Constant regions can produce DC; use offline highPass and fade for listening. No new dependencies; native validation pending.

## Heightmap export

exportHeightmap(float[] heights) writes width*height normalized heights, in row-major order, using weighted sRGB brightness multiplied by alpha. The current color and opacity controls apply, with the same component rounding as exportPixels. Transparent pixels map to zero height. Exact preallocated array size required; failure preserves the output and the image. Compatible with Model3D.createHeightmap. Native validation pending.

## Raster-to-MIDI sonification

exportPitches(lowPitch,highPitch,alphaThreshold,scan,int[] pitches) maps each pixel to a MIDI pitch by rounded weighted sRGB brightness across the inclusive pitch range 0–127. Alpha below threshold (1–255) maps to -1 (rest). Current color/opacity controls apply with RGBA8 rounding. Scan 0 is row-major, 1 column-major, 2 alternating horizontal rows (serpentine). Exact array size width*height, maximum 100000 pixels. Invalid input preserves output. Compatible with MidiSequence.importPitches; each pixel is a fixed-duration slot, adjacent equal pitches merge, velocity is configured by the MIDI importer. This is creative mapping, not optical music recognition. No new dependencies. Native validation pending.

## Raster-to-video crossfade

exportBlend(int[] targetPixels,float mix,int backgroundRGB,int[] pixels) exports an opaque RGBA8 frame. Both source (with current controls) and target (already processed RGBA8) are flattened over the selected RGB background, then interpolated linearly in encoded RGB with mix 0–1. Arrays must have exactly width*height*4 entries, maximum 4194304 pixels; target values 0–255. Output may alias target; invalid input leaves output unchanged. Source image is not modified. Use VideoWriter.appendFrame for lossless MKV output. Example dissolve_video.ck resizes both images to a common canvas, then writes a two-second dissolve. This is a crossfade, not motion-compensated interpolation. No new dependency; native validation pending.

## Raster capture foundation

RasterCapture.platform() returns 0 unknown, 1 Windows, 2 Linux, 3 macOS. Source IDs 1 camera and 2 screen; supported(source) reports whether a backend is implemented, deviceCount(source) returns detected count or -1 on invalid source/enumeration error; see backend-specific sections below. The initial foundation did not open devices; subsequent sections describe native backends. ingestFrame(width,height,seconds,int[] pixels) accepts caller-supplied top-down tightly packed straight RGBA8, dimensions <=8192 per side and <=4194304 pixels total, finite nonnegative timestamp, exact array size and channels 0–255. ready(), width(), height(), timestamp(), exportPixels(int[]) and clear() expose the last snapshot. Failed ingestion preserves the previous frame; failed export preserves destination. This is a testable shared frame contract, not live device capture. Native validation pending.

## Camera snapshots

Optional CMake MULTIMEDIA_CAMERA_CAPTURE (default ON) detects libavdevice using pkg-config; if absent, camera support is disabled and raster functionality remains available. supported(1) checks registered FFmpeg input format (not permission or device presence). deviceCount(1) returns count, 0 when backend absent, -1 when enumeration fails or is not supported. deviceName(1,index) returns an enumerated name or empty string; list may change between calls. captureCamera(name,width,height) explicitly opens a video input, decodes a frame into RGBA8, closes it and replaces the last snapshot only on success. Windows uses DirectShow video friendly name (without video= prefix); Linux uses /dev/videoN; macOS uses explicit AVFoundation camera name/index. No audio acquisition. Requested dimensions are negotiated by the backend; inspect actual dimensions. Timestamp is elapsed monotonic seconds since the snapshot request began, not device exposure time. Synchronous operation can block; a cooperative five-second interrupt deadline and packet limit are attempted, but driver calls may not honor interruption. Not suitable for audio realtime threads. Camera permission and driver errors return 0; no automatic permission bypass. Tests exercise validation and failure preservation without opening physical devices; native compile and device tests remain pending.

## Screen snapshots

MULTIMEDIA_SCREEN_CAPTURE (default ON) enables Windows GDI (system libraries) or optional Linux X11 via pkg-config. macOS and native Wayland screen capture are not implemented. supported(2) reports compiled backend; deviceCount(2) is 1 if primary/default screen dimensions are accessible, otherwise 0. deviceName(2,0) returns primary when accessible. screenWidth()/screenHeight() return dimensions or -1. captureScreen(x,y,width,height) captures an explicitly selected rectangle in primary/default screen coordinates, top-left origin, wholly inside the screen and within the existing frame size limits. RGBA8 alpha is opaque; timestamp measures monotonic request duration. Failed requests preserve the previous snapshot. No cursor compositing, window capture, secondary monitor selection, protected-content bypass or permission escalation. X11 is limited to TrueColor; the X server may fail/disconnect independently. Windows DPI virtualization may affect coordinates. Synchronous calls are unsuitable for real-time audio threads. Headless tests exercise invalid requests and state preservation; actual desktop acquisition requires manual validation.

## Importing captured images

RasterImage.importCapture(RasterCapture capture) copies the latest valid RGBA8 frame directly into the image, without a temporary file or ChucK pixel array. Dimensions and alpha are preserved; rendering controls reset to neutral, consistent with load/importPixels. Capture ownership and timestamp remain unchanged. Later edits or capture.clear() do not affect the other object. Invalid or empty capture returns 0 without changing image state. The imported image can use existing crop, resize, drawing, save, pixel export and conversion pathways. Native validation pending; headless tests use a programmatically ingested frame.

## Direct saving and manual device check

RasterCapture.save(path) saves the current frame with neutral rendering controls using existing raster formats and exclusive file creation. Empty/invalid capture, unsupported extension or existing file returns 0 without modifying the frame. No automatic capture or overwrite. The opt-in capture_snapshot.ck example takes a screen or camera selection and saves original and resized preview PNGs in the working directory. Use a non-sensitive desktop region or a camera you are authorized to use; no device capture is performed by automatic tests. For example, with the installed chugin path configured, run chuck --silent --chugin-path:<installed-chugins> capture_snapshot.ck:screen in a fresh working directory (use the actual script path). For a camera, pass two script arguments, e.g. quote the entire shell argument "capture_snapshot.ck:camera:USB Camera". Device names containing colons are not supported by this example. Device enumeration and actual capture success remain dependent on permissions, backend and environment. Native validation pending.

## Canvas operations (F03.01)

`RasterImage.resizeCanvas(width,height,offsetX,offsetY)` copies raw RGBA without resampling, clips outside the new canvas and fills uncovered areas with transparent black. Dimensions retain existing limits; offsets are bounded to ±8192. `trimAlpha(threshold)` crops to the bounding rectangle of raw alpha strictly greater than the integer threshold (0–255); if none qualifies it returns 0 without changing the image. Both return 1 on success, preserve non-destructive controls, and leave state unchanged on failure. GIM-01.05 and partial GIM-01.08; color-based trimming, thumbnails and layer adaptation remain open. Test group: raster-canvas-buffer (23 checks).

## Raster trimming and thumbnails (F03.02)

`RasterImage.trimColor(red,green,blue,alpha,tolerance)` crops to the bounding rectangle of pixels whose raw RGBA differs from the supplied background by more than the inclusive per-channel tolerance (all arguments 0–255). No foreground means failure with unchanged state. `source.thumbnail(destination,maxWidth,maxHeight,filter,overwrite)` creates an independent, aspect-preserving downscaled image (never upscales; dimensions rounded to nearest with minimum 1). Filter 0 nearest, 1 premultiplied-alpha bilinear. Raw samples and controls are copied separately. Rejects aliasing and existing destination unless overwrite=1. Both operations return 1 on success and 0 on failure; existing canvas and resampling methods remain unchanged. GIM-01.08/.11; layer adaptation GIM-01.12 remains open. Test group raster-trim-thumbnail: 28 checks.

## Raster layer stack (F03.03)

`RasterLayers` stores independent copies of `RasterImage` buffers and controls, ordered bottom to top (index 0 is bottom). `addLayer(sourceImage,layerName,x,y)` and `duplicateLayer(index)` append and return the index or -1; `layerCount`, `removeLayer`, `moveLayer`, `layerName`/`setLayerName`, `layerVisible`/`setLayerVisible`, `layerLocked`/`setLayerLocked`, `layerPosition(index,int[2])`/`setLayerPosition`, `getLayerImage(index,destination,overwrite)` and `setLayerImage(index,sourceImage,overwrite)` provide explicit programmatic access. Mutators return 1/0. Invalid visibility/lock getters return -1; invalid name returns empty. Indices shift on removal/reordering; duplicate preserves properties including lock. Lock prevents direct removal, reorder, rename, translation and content replacement, but not visibility changes, inspection or duplication; reordering another entry may shift a locked entry's index. Pixel buffers are independent; replacing content requires overwrite=1. Limits: 1024 layers, 256 MiB raw pixel storage per stack, offsets ±8192, names up to 4096 bytes. GIM-02.01–08 foundations; nested groups, merging, flattening, and canvas adaptation GIM-01.12 remain open. Test group raster-layer-model: 46 checks.

## Nested raster layer groups (F03.04)

`addGroup(groupName,parentIndex)` creates an empty group (parent -1 means root). `isGroup`, `layerParent`, `setLayerParent`, `childCount`, `childAt`, `effectiveVisible`, `effectiveLocked`, `worldPosition` expose the hierarchy; group and leaf entries share the existing positional indices. Parent references internally use stable IDs; reordering/removal of other entries cannot invalidate them. Reparenting rejects cycles, non-group parents and effective locks; local offsets remain unchanged. Siblings render in their relative bottom-to-top order in the entry vector; moveLayer only reorders siblings. World offsets sum ancestor offsets, visibility and locks inherit. Locked ancestors prevent descendant edits including visibility/lock changes and duplication, but not reading. A group may be removed only when empty and cannot yet be duplicated or used as a pixel buffer. Groups count toward the 1024-entry limit. Invalid layerParent returns -2; root returns -1. GIM-02.09/.10 structural implementation; group duplication, merge, flatten, canvas adaptation remain open. Test group raster-layer-groups: 51 checks.

## Hierarchical layer rendering (F03.05)

`layerBounds(visibleOnly,int[4])` returns x,y,width,height of leaf buffers, optionally excluding hidden branches. `render(destination,x,y,width,height,overwrite)` renders onto an explicit transparent canvas; `renderFit(destination,int[2] origin,overwrite)` fits the visible leaf bounds and reports world origin. Both preserve the stack and apply existing image controls using source-over in sibling order. Groups currently pass through; advanced blend modes are separate. `mergeGroup(index,overwrite)` replaces a group with a rendered leaf at its original sibling position, discards its hidden descendants and rejects locked descendants; it uses local visible bounds even when the group itself is hidden. `flatten(overwrite)` replaces the entire stack with one transparent-background layer using visible bounds, discarding hidden entries; rejects any locked entry. Both destructive operations require overwrite=1 and fail without modification for empty visible content or unsupported bounds/offsets. Group merge is quantized to RGBA8 and may not reproduce pass-through rounding exactly for complex translucent overlaps. `mergeVisible` preserving hidden entries and group duplication remain open. GIM-01.12, GIM-02.11/.13 foundations; test group raster-layer-render: 48 checks.

## Layer consolidation (F03.06)

`duplicateGroup(index)` deep-copies the group and all descendants, preserving local positions, visibility, locks, sibling ordering and raw image controls. New internal IDs are assigned; the new group is appended among its siblings and its index returned, or -1 on failure. An ancestor lock prevents duplication; copying a locked group itself is allowed. `mergeVisible(overwrite)` replaces all effectively visible image leaves with one root-level rendered layer named `Merged visible`; hidden leaves and existing group containers are retained, including their parent relationships, offsets and locks. Hidden entries retain relative ordering, but if made visible later they are below the merged root layer. Visible locked leaves prevent the merge; hidden locked entries do not. Requires overwrite=1; empty visible content and unsupported bounds fail without modification. This complements `flatten`, which discards hidden entries. GIM-02.12 and group duplication. Test group raster-layer-consolidation: 48 checks. Native validation pending.

## Blend modes (F03.07)

`RasterImage.compositeMode(x,y,width,height,int[] pixels,float opacity,int mode)` composites straight RGBA8 input over the raw destination with source-over alpha and a blend function in normalized sRGB component space. Modes: 0 normal, 1 multiply, 2 screen, 3 overlay, 4 soft light, 5 hard light, 6 difference, 7 addition, 8 subtraction (backdrop minus source), 9 lighten, 10 darken, 11 hue, 12 saturation, 13 luminosity, 14 color. Nonseparable modes use weighted luminosity (0.3/0.59/0.11), saturation range and gamut clipping. Existing composite() is unchanged; invalid input is rejected before mutation. Layer blend properties and dissolve remain open. GIM-03.01/.02/.04–17. Test group raster-blend-modes: 75 checks.

## Layer blend properties and dissolve (F03.08)

`RasterImage.compositeDissolve(x,y,width,height,pixels,opacity,seed)` performs seeded binary-alpha source-over using source-local pixel coordinates and source alpha times opacity as the coverage probability. `RasterLayers` leaf properties: `layerBlendMode`/`setLayerBlendMode` (0–14 as above, 15 dissolve), `layerOpacity`/`setLayerOpacity` (0–1, multiplied by controlled image alpha), `layerDissolveSeed`/`setLayerDissolveSeed` (integer seed). Defaults normal, opacity 1, seed 0. Groups remain pass-through and do not accept these properties. Effective locks prevent changes. Rendering and full-stack merge use these properties; group merge rejects backdrop-dependent modes 1–14 rather than silently changing the result. Group merge of normal/dissolve remains subject to RGBA8 rounding. Test group raster-layer-blend: 63 checks. GIM-03.03 and layer integration; native validation pending.

## RGBA channel operations (F03.09)

`extractChannel(channel,values,controlled)` extracts one channel (0=R,1=G,2=B,3=A) to an exactly sized integer array, optionally applying controls. `writeChannel`, `fillChannel`, `invertChannel`, `copyChannel` modify raw components without changing the other channels or controls. `combineChannels(width,height,redValues,greenValues,blueValues,alphaValues,overwrite)` interleaves four arrays into an RGBA image, resets controls on success and requires overwrite=1 for an existing image. Auxiliary channels remain ordinary independent ChucK arrays (creation/copy/removal via array operations); fixed RGBA8 layout never physically drops alpha. `fillChannel(3,255)` sets raw alpha opaque; `makeOpaque(r,g,b)` bakes controlled appearance onto an opaque background and resets controls, useful before JPEG export/transmission. `colorToAlpha(r,g,b)` removes the chosen background component in normalized RGB, computes minimum coverage needed to reconstruct the source color over that background, multiplies original alpha by coverage, and preserves controls; RGBA8 rounding applies. Invalid input is rejected before modification. GIM-04.01–11, auxiliary array capabilities require native verification. Test group raster-channels: 40 checks.

## Layer masks (F03.10)

`createMask(index,value,overwrite)`, `importMask(index,float[] values,overwrite)`, `exportMask(index,float[] values)`, `maskFromAlpha(index,overwrite)`, `copyMask(sourceIndex,destinationIndex,overwrite)`, `invertMask(index)`, `removeMask(index)`, `maskEnabled(index)`, `setMaskEnabled(index,enabled)`, `applyMask(index,overwrite)` provide per-leaf masks. Normalized row-major coverage is quantized to 8 bits; rendering multiplies controlled alpha by enabled mask before blend/dissolve. Applying bakes mask into raw alpha and removes it; requires enabled mask and overwrite=1, may differ by one rounding step when opacity controls are non-default. Alpha extraction uses raw alpha without removing it. Copies are independent, including duplicateLayer/duplicateGroup. Masks count toward the 256 MiB stack budget; replacement images must match existing mask dimensions. Groups do not have masks. Normalized selection arrays can be imported directly; selection construction remains GIM-06. GIM-05.01–09. Test group raster-layer-masks: 59 checks, native validation pending.

## Raster selections (F03.11)

Selections are row-major normalized float arrays of explicit dimensions, interoperable with `RasterLayers.importMask`. `RasterIO.selectShape(width,height,x,y,shapeWidth,shapeHeight,ellipse,selection)` selects rectangle (0) or ellipse (1) using pixel centers. `selectPolygon` uses even-odd inclusion and paired XY vertices (3–1024 vertices, bounded pixel/vertex work). `RasterImage.selectColor(r,g,b,a,tolerance,selection)` compares raw RGBA with inclusive per-component tolerance; `selectContiguous(x,y,tolerance,diagonal,selection)` flood-fills against seed RGBA using 4 or 8 connectivity. `RasterIO.fillSelection` creates full/empty or uniform coverage; `combineSelections(width,height,first,second,destination,mode)` supports 0 union=max, 1 intersection=min, 2 subtraction=max(0,A-B), 3 XOR=abs(A-B), 4 inversion=1-A (second ignored). `filterSelection(width,height,source,destination,radius,mode)` uses separable square windows, zero outside canvas, modes 0 dilation, 1 erosion, 2 box feather, 3 internal contour=source-eroded. Radius 0–8192, linear-time passes; large images require temporary buffers. `copySelection` snapshots/restores in memory without quantization; persistent serialization via existing image APIs is not a dedicated selection file format. Outputs may alias inputs for copy/boolean/filter; invalid inputs rejected before writes. Geometry is binary, not antialiased. GIM-06.01–18; test group raster-selections: 46 checks, native validation pending.

## Raster/vector path bridge (F03.12)

Reuse VectorImage's existing editable path commands (`addPath`, `getPath`, `setPath`, `reversePath`, `joinPaths`, shape duplication/removal/transforms/style, SVG loading/saving). `RasterIO.selectionToBytes(width,height,float[] source,int[] destination)` converts normalized coverage to RGBA8 alpha samples by nearest rounding; `selectionFromBytes` converts 0–255 to normalized coverage. Exact array sizes required, invalid samples rejected before destination mutation. For selection-to-path, pass the byte array to `VectorImage.importSelection`; existing thresholding and horizontal-run limit (819 runs) apply. For path-to-selection, use `VectorImage.exportAlpha` then `selectionFromBytes`; fill and stroke are rendered by the existing vector backend. `RasterImage.paintSelection(float[] coverage,red,green,blue,opacity,mode)` source-over paints a solid color weighted by coverage and opacity using existing blend modes 0–14, preserves raw pixels outside selection and non-destructive controls. No new vector engine, no direct chugin linkage. `joinPaths` concatenates compatible compound paths, not a geometric boolean union; path boolean union and dedicated control-point editing remain subject to vector phase/audit. Test group raster-vector-path-bridge: 40 checks. Local manifest reset after previous validated checkpoint; global retained. Native validation pending.

### Programmable brush strokes

`RasterImage.brushStroke(RasterImage brush, float[] coordinates, float scale, float angle, float opacity, float spacing, int mode, int filter)` paints an RGBA tip at XY pixel centers, spaced in pixels along a polyline, including both endpoints. Angle is radians; filter 0 nearest, 1 premultiplied bilinear; modes 0–14 are existing blends, 15 erases alpha while retaining RGB. Raw brush pixels are snapshotted, destination controls retained. Repeated stamps accumulate. Scale 0.01–64, spacing 0.25–8192, at most 4096 points and 16384 stamps; radius and work budget bounded. Invalid inputs return 0 before painting. Dynamic per-stamp parameters and smudge remain separate work.

### Brush dynamics

`RasterImage.brushDynamics(RasterImage brush, float[] stamps, int seed, int mode, int filter)` accepts consecutive 13-float records: x, y, scaleX, scaleY, angle (radians), opacity, hardness, force, flow, red, green, blue, scatter (pixels). Opacity, force and flow multiply; RGB factors modulate the tip, and hardness below 1 applies radial feathering. Scatter is seeded square-distributed jitter per axis. The caller controls spacing, simulated pressure, velocity, direction and progression by generating records using ChucK or existing control/keyframe APIs. Same seed and inputs reproduce the jitter. All records are validated before painting. Limits match brushStroke (16384 stamps, 100M estimated samples). No automatic keyframe binding or GIMP-identical pressure model is implied.

### Smudge and ink

`RasterImage.smudgeStroke(float[] coordinates, float radius, float strength, float pickup)` initializes a premultiplied color reservoir at the first center, then drags it along subsequent explicit centers with radial falloff. Pickup mixes the pre-stamp center color into the reservoir for the next stamp. Centers must be inside the image; radius 0.5–256, strength/pickup 0–1. `createInkTip(int width, int height, int red, int green, int blue, int overwrite)` creates a 4x4 supersampled elliptical RGBA tip, up to 1024 per axis, for brushStroke/brushDynamics. This is a procedural nib rather than a physical ink simulator. Path sampling remains caller-driven.

### Pattern painting

`RasterImage.paintPattern(RasterImage tile, float[] coverage, float[] matrix, float opacity, int mode, int filter)` repeats a snapshot of the raw RGBA tile over the destination. Coverage is a normalized full-image selection. The six coefficients map destination pixel centers to tile coordinates: u=m0*x+m1*y+m2, v=m3*x+m4*y+m5. Identity is [1,0,0,0,1,0]. Negative coordinates wrap, including bilinear interpolation across seams. Filter 0 nearest or 1 premultiplied bilinear; existing blends 0–14. Finite nonsingular transforms required. Destination controls preserved. Uniform/color/contiguous fills use existing fillSelection/selectColor/selectContiguous and paintSelection; tiles can be created with existing image APIs.

### Gradient painting

`RasterImage.paintGradient(float[] coverage, float[] stops, float[] field, int kind, int repeatMode, int reverseRamp, int interpolation, float opacity, int mode)` accepts 2–256 strictly increasing normalized [position,R,G,B,A] stops starting at 0 and ending at 1. Six affine coefficients map pixel centers to u,v as with paintPattern. Kinds: 0 linear u, 1 mirrored linear abs(u), 2 radial hypot(u,v), 3 square max(abs(u),abs(v)), 4 symmetric conical abs(angle)/pi, 5 asymmetric conical angle modulo one turn, 6 spiral radius+angle/turn, 7 custom scalar field (one finite value per pixel; caller may supply a selection-distance field). Repeat 0 clamp, 1 sawtooth, 2 triangle; reverse 0/1; interpolation 0 premultiplied sRGB linear, 1 smoothstep sRGB, 2 premultiplied linear-light. Existing blend modes 0–14; normalized coverage; controls preserved. Custom field generation and exact GIMP shape equivalence are not included.

### Projective cloning

`RasterImage.cloneSelection(RasterImage source, float[] coverage, float[] matrix, float opacity, int mode, int filter, int border)` samples a snapshot of the source (including self-cloning), using a row-major 3x3 inverse homography from destination pixel centers to source coordinates. Blend modes 0–14, filter 0 nearest or 1 premultiplied bilinear, border 0 transparent/no paint, 1 clamp, 2 periodic. Normalized nonsingular matrix required; near-zero homogeneous denominators skip painting. Destination controls preserved. Source transparency is composited, not copied destructively. Healing and local corrective filters are separate work.

### Local corrective retouch

`retouchSelection(float[] coverage, int kind, int radius, float amount, float threshold)` uses an immutable source and preserves alpha. Kinds 0 lighten toward white, 1 darken toward black, 2 suppress red excess, 3 alpha-weighted box blur, 4 unsharp correction, 5 thresholded channel median for specks and scratches. Radius 1–16 for neighborhood filters, clamp border, amount and threshold normalized. `healSelection(RasterImage source, float[] coverage, int offsetX, int offsetY, int radius, float amount)` transfers source detail with a surrounding-ring mean correction; snapshots both images, preserves destination alpha, skips transparent centers or out-of-bounds source. Not a Poisson solver or automatic defect detector. Neighborhood work budgets bound runtime. Both methods retain destination controls.

### Tonal adjustments

`adjustTone(float[] coverage, int kind, float[] parameters)` operates on raw RGBA8, preserving alpha and controls. Kinds and parameter order: 0 brightness [offset]; 1 contrast [factor]; 2 exposure [EV] in linear light; 3 gamma [gamma], exponent 1/gamma; 4 levels [inputBlack,inputWhite,gamma,outputBlack,outputWhite]; 5 grayscale []; 6 invert []; 7 posterize [levels]; 8 threshold [threshold]; 9 RGB offsets [R,G,B]; 10 channel mixer [row-major 3x3]. Grayscale/threshold use weighted encoded RGB. `applyColorLUT(float[] coverage,float[] table)` accepts 256 shared or 768 channel-major normalized values; compatible with curves sampled by MediaCurve. Both interpolate through selection coverage and validate all parameters before editing. HSV/LCH and histogram adjustments remain separate work.

### Chromatic adjustments

`adjustChroma(float[] coverage, int kind, float[] parameters)` shares MediaColor conversion mathematics. Kinds: 0 HSV [hueDegreesOffset,saturationFactor], 1 HSL [hueDegreesOffset,saturationFactor], 2 LCH [hueDegreesOffset,chromaFactor], 3 colorize [hueDegrees,saturation,lightnessBias] (0.5 neutral bias), 4 invert HSV value [], 5 replace RGB [sourceR,sourceG,sourceB,targetR,targetG,targetB,tolerance] normalized, maximum channel distance. Factors 0–4, hue offset ±3600, gamut clipped to sRGB, coverage mixes encoded RGB, alpha and controls preserved. Temperature and automatic tonal analysis remain separate work.

### Automatic tone

`adjustAutoTone(float[] coverage, int kind, float amount, float[] parameters)` preserves alpha and controls. Kinds: 0 relative warmth [bias -1..1], opposing red/blue gains in linear light (not Kelvin or chromatic adaptation); 1 gray-world white balance []; 2 weighted luma histogram equalization []; 3 weighted selection luma min/max normalization []; 4 shadows/highlights [shadowLift,highlightReduction] both 0..1. Statistics weight selection and alpha, flat or empty selections are no-ops, white-balance gains limited to 0.25–4. Luma corrections apply a common encoded RGB offset with gamut clipping. Shadows/highlights are global tonal curves applied locally by coverage, not spatially adaptive recovery. Amount 0..1. No ICC or HDR.

### Spatial filters

`filterSpatial(float[] coverage, int kind, int radius, float amount, float[] parameters)` uses a snapshot, clamp borders, radius 1–32 and a 100M sample budget. Kinds: 0 Gaussian [sigma]; 1 selective Gaussian [sigma,RGBDistanceThreshold]; 2 median [threshold]; 3 linear motion [angleRadians]; 4 rotational [centerX,centerY,angleRadians]; 5 zoom [centerX,centerY,fraction]; 6 pixelate []; 7 bilateral [spatialSigma,rangeSigma]; 8 unsharp [sigma]. Blur/pixelate interpolate premultiplied alpha; median/unsharp preserve alpha. Coverage and amount mix the result. Pixelation uses origin-aligned block means. No bokeh, depth maps, wavelet or curvature-flow equivalence is claimed.

### Aperture and detail filters

`blurRadiusMap(float[] coverage,float[] radii,int kind,int radius,float amount)` accepts normalized per-pixel radius multipliers, maximum radius 1–32, kind 0 Gaussian, 1 disk, 2 diamond. Zero radius preserves pixels. Snapshot, clamp borders, premultiplied alpha, 100M sample budget. Caller can derive the radius field from depth/focus; this is a gather-based aperture approximation, not physical depth occlusion. `filterDetail(float[] coverage,int kind,int stride,float amount)` uses snapshot and preserves alpha: 0 dilated binomial smoothing (a-trous low-pass stage), 1 high pass centered on 128, 2 symmetric nearest neighbor (four pairs), 3 odd-row spatial deinterlace (even rows retained; stride 1 recommended). Stride 1–32. Not a full wavelet reconstruction, DCT denoise or curvature flow.

### Transform denoise and iterative filters

`filterTransform(float[] coverage,int kind,int levels,float threshold,float amount)` preserves destination alpha and controls. Kind 0 orthonormal block DCT 8x8, soft AC threshold and inverse transform; edge padding by replication; levels ignored. Kind 1 undecimated multiscale binomial decomposition, soft detail threshold and reconstruction. Kind 2 explicit curvature-flow approximation with fixed time step 0.125; threshold ignored. Kind 3 thresholded cross-neighbor edge smoothing, not geometric coverage reconstruction. Levels 1–8, threshold and amount 0–1. Processes premultiplied color with original alpha retained; may alter colors near alpha transitions. Selection applied to final result. Max 1048576 pixels and DCT work budget. No exact GIMP equivalence claimed.

### Procedural noise

`paintNoise(float[] coverage,int kind,int seed,int octaves,float[] parameters,float amount)` paints deterministic grayscale, retaining alpha and controls. Kinds: 0 Perlin gradient noise sampled at z=0; 1 2D simplex; 2 cellular nearest-feature distance; 3 solid 3D gradient noise; 4 octave-summed gradient noise (plasma-like fBm). Parameters [scaleX,scaleY,offsetX,offsetY,z], positive scales, finite absolute parameters <=10000; octaves 1–8 (used by kind 4). Selection and amount 0–1 mix RGB. Shared header media_noise.h allows later native adapters; no new ChucK scalar or 3D API yet. Plasma is fBm, not a recursive diamond-square implementation. No exact GIMP equivalence claimed.

### Procedural patterns

`paintProcedural(float[] coverage,int kind,int seed,int iterations,float[] parameters,float amount)` paints normalized grayscale preserving alpha and controls. Parameters [scaleX,scaleY,offsetX,offsetY,p,q]. Kinds: 0 checker; 1 grid (p line width); 2 seeded diagonal Truchet maze-like tiles (p width, not a connected DFS maze); 3 Mandelbrot; 4 Julia (p,q complex constant); 5 radial sinc-squared diffraction-like pattern (p frequency, not a physical optics solver); 6 sine (p phase radians); 7 spiral (p radial frequency,q angular multiplier); 8 smooth periodic Perlin blend (p,q integer periods 1–256). Iterations 1–512 used by fractals, normalized amount/coverage, work budget. Colorization can be applied separately via LUT/gradient. No exact GIMP equivalence claimed.


`distortGeometry(int kind,float[] parameters,int filter,int border)` performs same-size inverse warps using existing RGBA sampling. Parameters [centerX,centerY,radius,strength,frequency] in pixel coordinates; radius positive, strength -100..100, frequency 0..100. Modes 0 barrel, 1 pincushion (opposite radial coefficient signs), 2 signed radial polynomial correction (frequency is nonnegative quartic coefficient), 3 horizontal sine wave, 4 radial ripple, 5 local twist (radians), 6 radial pinch, 7 sinusoidal row displacement. Zero strength is identity. Filter 0 nearest/1 premultiplied bilinear; border 0 transparent/1 clamp. Controls preserved; image alpha resampled. Elementary geometric variants, not exact GIMP equivalents; arbitrary curves/row offsets can use warpDisplacement. Optical modes and remaining variants are tracked separately.


`distortOptics(int kind,float[] parameters,int filter,int border)` uses same-size inverse mapping and existing RGBA sampler. Parameters [centerX,centerY,radius,value]; radius positive, value (0,10]. Modes 0 elementary spherical-interface refraction (relative index; total internal reflection yields transparent); 1 spherical radial distortion (value capped at 1); 2 cylindrical panoramic view (angular multiplier); 3 stereographic little-planet sampling from equirectangular source (scale). Not optical ray tracing, panorama stitching or exact GIMP equivalence. Panorama seam interpolation is not periodic; output size unchanged. Filters and borders as distortGeometry. Mosaic, wind and remaining curve variants deferred to residual audit.


`lightAndShadow(float[] coverage,int kind,int radius,float[] parameters,float amount)` applies SDR effects to the existing RGBA8 canvas. Parameters [x,y,red,green,blue,strength], RGB and strength normalized. Modes 0 outer shadow (offset), 1 inner shadow, 2 sampled long shadow, 3 directional light (x,y direction, z=1), 4 point light (x,y position, z=max(1,radius)), 5 ambient multiplication, 6 directional grayscale emboss. Shadow radius 0–32 uses separable box smoothing, long shadow uses radius-dependent samples. Shadow extends alpha only within existing canvas; inner shadow and lighting preserve alpha. RGB tint applies to modes 0–5; emboss uses direction only. Elementary luminance-derived normals, not 3D illumination or exact GIMP equivalence. Coverage is destination coverage. Work budget and validated parameters; controls preserved.


`luminousEffect(float[] coverage,int kind,int radius,float[] parameters,float amount)` applies seven elementary SDR effects preserving alpha, canvas and controls. Parameters [centerX,centerY,scale,red,green,blue,threshold], scale positive, RGB and threshold normalized, radius 0–128. Modes 0 lens-like reflection with mirrored ghost; 1 radial supernova with 16 rays; 2 softglow (blurred luminance); 3 bloom (blurred threshold excess); 4 inner glow (alpha minus blurred alpha); 5 radial tinted vignette (threshold start); 6 bevel-like shading from alpha differences. Blur uses existing separable box smoothing with zero padding. Fully transparent pixels unchanged. Not physically based optics, HDR, mesh bevel or exact GIMP equivalence. Also corrects lightAndShadow smoothing to selectionWindow mode 2 (box), rather than mode 0 (maximum).


`disturbNoise(float[] coverage,int kind,int seed,int radius,float probability,float amount,float[] parameters)` perturbs existing RGBA8 pixels, not a generated noise texture. Modes 0 independent RGB uniform perturbations, 1 HSV, 2 CIELCH, 3 Hurl random RGB, 4 Pick immediate neighbor, 5 Slur upward-biased neighbor, 6 Spread random radius. Three normalized parameters set channel amplitudes for modes 0–2 (HSV hue/saturation/value, LCH lightness/chroma/hue); ignored by modes 3–6. Radius 0–128, used by Slur/Spread; Pick uses one-pixel neighborhood. Probability, coverage and amount normalized. Coordinate-derived seed and existing RNG; no global RNG mutation. Immutable source snapshot, clamped borders and preserved alpha/controls; transparent source/destination pixels skipped. CIELCH uses existing D65 conversion and sRGB clipping, no ICC. Single pass, elementary variants rather than exact GIMP algorithms.


`detectEdges(float[] coverage,int kind,int radius,float sigma,float gain,float amount,int output)` uses alpha-weighted luminance and clamped borders with signed double intermediates. Modes 0 DoG (two normalized separable Gaussian kernels, sigma and 2*sigma), 1 Sobel, 2 four-neighbor Laplacian, 3 Prewitt, 4 Roberts, 5 eight-direction Kirsch, 6 central finite differences, 7 neon-like tinted Sobel. Output 0 absolute magnitude, 1 centered signed response (gradient modes use magnitude), 2 direction encoded in grayscale (zero for DoG/Laplacian). Radius 1–32 and sigma 0.1–32 used by DoG, gain 0–100, amount/coverage normalized. Preserves alpha, canvas and controls. Neon is an elementary edge colorization, not exact GIMP equivalence. No HDR or new dependencies.


`convolveRaster(float[] coverage,int kernelWidth,int kernelHeight,int anchorX,int anchorY,float[] kernel,float divisor,float bias,float amount,int border,int output)` uses shared media_convolution kernelSum (correlation orientation; reverse coefficients for convolution), signed double accumulation over premultiplied RGB, divisor, unpremultiplication and bias. Kernel up to 65x65, explicit anchor, nonzero divisor, output 0 signed clipped or 1 absolute before bias. Border 0 transparent, 1 clamp, 2 wrap; alpha preserved. `morphologyRaster(float[] coverage,int kind,int radius,int channel,float threshold,float amount)` uses 0 square dilation, 1 square erosion (zero outside), 2 capped Manhattan distance to threshold class, 3 RGB normal map from central differences of chosen channel, radius as height scale. Radius 1–128, channel 0–3 (RGBA), normalized threshold and amount. Modes 0–2 modify selected channel including alpha if requested; normal map preserves alpha. Existing selectionWindow and sampler reused. Controls/canvas preserved. Shared numeric kernel available to other media; adapters not yet implemented. No graph or new dependency.


`pixelArithmetic(RasterImage source,float[] coverage,int kind,int zeroPolicy,int channels,float amount)` operates on equal-sized RGBA8 buffers, straight normalized channels, snapshot semantics and saturating output. Modes 0 absolute signed difference, 1 sum, 2 signed subtraction clipped, 3 normalized product, 4 quotient. Zero denominator policies 0 zero, 1 one, 2 preserve destination. Channel bitmask 1 red,2 green,4 blue,8 alpha. `propagateValues(float[] coverage,int kind,int radius,int channel,float threshold,float amount)` propagates RGB from maximum (0) or minimum (1) selected-channel neighbor in a Manhattan neighborhood, threshold minimum normalized difference, deterministic first strict extremum, radius 1–32, alpha preserved. Both preserve controls and canvas. Single-pass elementary propagation, not exact GIMP equivalence. No graph.


`artisticEffect(float[] coverage,int kind,int radius,int seed,float[] parameters,float amount)` applies elementary RGBA8 artistic effects, preserving alpha/canvas/controls. Radius 1–32; three normalized parameters [p,q,r]. Modes 0 canvas (p strength); 1 cartoon (p edge threshold,q levels); 2 mosaic (p grout width,q seeded rotation,r grout gray); 3 glass (p radial tile displacement,q wave); 4 oil painting (p intensity bin count, circular dominant-bin average); 5 photocopy (p threshold,q edge influence); 6 textile (p strength); 7 weave (p strength, alternating directions). Snapshot sampling, clamp borders, normalized coverage/amount. Not exact GIMP implementations; SLIC, Waterpixels, impressionism and LIC remain separate. No HDR or dependencies.


`stylizeRaster(float[] coverage,int kind,int step,int iterations,int seed,float[] parameters,float amount)` offers 0 SLIC-inspired local RGB/spatial clustering, 1 Waterpixels-inspired marker-controlled minimax watershed with spatial penalty, 2 seeded gradient-oriented impressionistic brush approximation, 3 bidirectional LIC-like integration along image isophotes. Step 2–64, iterations 1–16 (clustering only), two normalized parameters [p,q]: spatial weight for 0/1; brush elongation and orientation jitter for 2; integration step for 3. Seed used by mode 2. Coverage/amount normalized; alpha and controls preserved. Limits: 1,048,576 pixels plus work budget, no SLIC connectivity enforcement, RGB rather than Lab clustering, watershed variant not exact GEGL, LIC integrates source colors rather than external noise/field, brush rendering is approximate. No new dependencies or general-purpose segmentation subsystem.


`decorativeEffect(float[] coverage,int kind,int radius,int seed,float[] parameters,float amount)` offers 0 solid inner border, 1 feathered inner border, 2 antialiased rounded corners, 3 vintage tint/vignette/grain, 4 slide-like inner frame with transparent perforation marks, 5 low-frequency fog, 6 procedural stains, 7 stencil-like carving, 8 chrome-like tonal remapping, 9 decorative relief. Parameters [r,g,b,strength,threshold/grain], normalized; radius 1–8192, seed for grain/noise. Existing canvas retained; border/frame may increase alpha, rounded corners/perforations reduce alpha; other modes preserve alpha. Coverage and amount normalized. Elementary SDR variants, not exact GIMP implementations; no new dependency.


`mapCoordinates(int width,int height,float[] coordinates,int relative,int filter,int border)` accepts interleaved source pixel-center coordinates (relative=0) or offsets (relative=1). `projectTexture(int width,int height,int kind,float[] parameters,int filter,int border)` accepts normalized [centerX,centerY,scaleX,scaleY] (positive scales). Modes 0 planar, 1 orthographic sphere UV, 2 front cylinder UV, 3 Cartesian source to polar output, 4 polar source to Cartesian output, 5 periodic texture coordinates (center fields serve as offsets and scale as repetitions; choose wrap). Output size explicit, source sampled before replacement, alpha premultiplied for bilinear, filter 0 nearest/1 bilinear, border 0 transparent/1 clamp/2 wrap. Sphere/cylinder are elementary UV sampling, not 3D rendering. Shared warpRaster now supports wrap; earlier public adapters with explicit border checks retain their limits. Box face UV and seamless blend, thumbnails, fractal/recursive/illusion/paper tiles remain separate. No new dependencies.


`advancedRemap(int width,int height,int kind,int iterations,int seed,float[] parameters,int filter,int border)` supports seven elementary inverse mappings. Six finite parameters: mode 0 complex quadratic iteration (p0,p1 constant); 1 kaleidoscopic illusion (p0 sector count,p1 angular offset); 2 recursive affine (six row-major coefficients); 3 paper-tile-like seeded displacement (p0 tile size,p1 normalized shift; clipped to original tile, transparent gaps); 4 periodic edge blend (p0 blend fraction 0–0.5, premultiplied RGBA, wrap sampling); 5 repeated miniatures (p0,p1 integer repetition counts); 6 cube-face UV from equirectangular source (p0 face 0–5: +X,-X,+Y,-Y,+Z,-Z). Iterations 1–32 used by modes 0/2; filter and border as mapCoordinates (mode4 always wraps). Output dimensions explicit. No 3D renderer, no exact GEGL/GIMP equivalence; recursive mode does not composite intermediate copies, paper tiles do not overlap, seamless blend quality depends on source, box mode outputs one face per call. Controls retained.


F03.41 gap recovery: `recursiveComposite(width,height,iterations,matrix,opacity,filter,border)` adds source-over composition of every transformed copy on transparent canvas, in increasing iteration order. Six row-major inverse affine coefficients; no intermediate image resampling. `paperComposite(tile,seed,shift,opacity,filter)` translates source tiles independently, composites overlaps in row-major order and clips only to canvas; deterministic integer displacement, no rotation. Existing advancedRemap mode4 blends mirrored opposite edges with exactly half-weight at outer pixel centers for nonzero blend fraction, including corners. These are improvements to GIM26.05/.06/.08, not full GEGL equivalence. Remaining limitations (including SLIC connectivity, full LIC inputs, richer filters and format-specific parity) remain open for audit, not excluded.


## F03.42 consolidation and audit boundary

The F03 delivery plan is not a certificate of complete GIMP parity. Existing warpMatrix and warpDisplacement retain their original border 0/1 contract; new mapping APIs support wrap (2). Regression checks exercise rejection, unchanged state and premultiplied wrap sampling. Static manifest audit at base 916d3328: 156 Global groups, 47 raster-prefixed groups, no duplicate Global entries, every group name present in Python registry text; this is not execution evidence. Final group raster-final-consolidation appended to both manifests.

Open limitations: exact GEGL/GIMP effect semantics and format parity; SLIC connectivity and Lab clustering; Waterpixels parity; external LIC vector/noise input; richer distortion variants, morphological metrics and kernels; UV/rendering interoperability; performance and representative visual fixtures. Earlier per-feature limitations remain in force unless specifically superseded. These are not new exclusions. HDR, ICC exclusions and graph exclusion unchanged. No new dependency or renderer. Full native validation required before closing the delivery checkpoint; capability-level certification requires separate evidence and must not be inferred from smoke PASS counts.

### Ordered layer effects

`RasterLayers.configureLayerEffect(layer,effect,gain,offset,opacity,mode)`
appends a stage when `effect` is -1 and updates the stage at an existing index
otherwise. The return value is the stage index or -1 on failure. Each stage
applies a uniform RGB gain in [0,4], a normalized RGB offset in [-1,1], a
blend mode in [0,14] from `compositeMode`, and an opacity in [0,1]. It preserves
alpha. Stages run in order before layer image controls and compositing.

Use `enableLayerEffect(layer,effect,enabled)`, `moveLayerEffect(layer,from,to)`
and `removeLayerEffect(layer,effect)` to edit the stack. All indices are
zero-based. `maskLayerEffect(layer,effect,values)` takes one normalized
coverage value per source pixel in row-major order. Pass an empty array to
clear the effect mask. A duplicated layer has an independent copy of the
stack. A layer with effects accepts replacement pixels of the same dimensions.

`render` and `renderFit` evaluate the stack whenever they render a leaf.
`getLayerImage` reads the original layer image. `applyLayerEffects(layer,1)`
writes the evaluated RGB pixels to the layer and clears its stack. The
overwrite flag must be 1. Mutations require an unlocked leaf and return 1
on success and 0 on failure, except for `configureLayerEffect`.
