# VectorIO (experimental)

Optional native Chugin for SVG validation, saving SVG markup and rendering SVG to PNG. Uses librsvg >= 2.46 and Cairo. No VM changes.

Linux (Debian/Ubuntu): install build-essential, pkg-config, librsvg2-dev and libcairo2-dev. macOS: install librsvg, cairo and pkg-config. Run make here, then use a matching ChucK binary (DLL API 10.2):

    chuck --silent --chugin-path:. example.ck

API:

- VectorIO.valid(string path): 1 if librsvg accepts the SVG, 0 on failure.
- VectorIO.save(string svg, string path): validate and save the supplied SVG markup, returning 1 on success or 0 on failure.
- VectorIO.render(string source, string destination, int width, int height): render to PNG, returning 1 on success or 0 on failure. Dimensions must be 1–4096 pixels.

Outputs must not exist. The save operation preserves the supplied SVG text; it does not convert a ChuGL scene to vector graphics. No vector shape editing API, DOM import, EPS/PDF export or SVG animation support is provided. External relative resources may not resolve because SVG is loaded without a base URI. Use trusted local inputs; these operations are synchronous and not intended for real-time audio processing.

Build and runtime validation are pending. Windows build is not provided yet.

## Persistent VectorImage

```chuck
@import "VectorIO";
VectorImage image;
if(image.load("input.svg")) {
    100.0 => image.x;
    1.5 => image.scaleX;
    1.5 => image.scaleY;
    30.0 => image.rotation;
    0.8 => image.opacity;
    <<< image.render("output.png",1280,720) >>>;
}
```

The SVG is parsed once and retained as a native librsvg handle. Each instance has independent controls. load(path) and setSvg(markup) replace the document and reset controls only on success; input limit 16 MiB. loaded(), clear(), reset(), render(path,width,height) operate on the current document. Six float getter/setter pairs: x/y (output-pixel translations, +/-32768, default 0), scaleX/scaleY (0.001–64, default 1), rotation (clockwise degrees, +/-1e9, default 0), opacity (0–1, default 1). Scale and rotation are around the center of the output viewport, then translation is applied. Invalid setters return NaN and preserve previous values. Cairo renders the SVG into a group before applying opacity, preserving correct compositing for overlapping shapes. Output is PNG on a transparent canvas, 1–4096 pixels per axis, clipped to the canvas, exclusive creation. No SVG DOM or individual shape editing yet; transforms are global and non-destructive. No dependency on KeyframeIO; any numeric source may drive setters. Synchronous offline operations, not real-time safe. Thirty new smoke checks plus independent RGBA assertions await execution.

## Procedural vector synthesis

VectorImage.create(width,height) starts an empty editable SVG canvas (1–4096 pixels). addRect(x,y,w,h,rgb,alpha), addCircle(x,y,radius,rgb,alpha), addLine(x,y,x2,y2,strokeWidth,rgb,alpha), addPolygon(float[] xy,rgb,alpha) add shapes in paint order. RGB is packed 0xRRGGBB and alpha is 0–1. Polygon accepts 3–4096 XY pairs. shapes() counts generated shapes; removeShape(index) removes one. Imported SVG supports rendering and raw save, but shapes() returns -1 and structural editing is unavailable. Generated documents are limited to 4096 shapes and 16 MiB; edits rebuild and reparse the SVG transactionally and preserve global controls. save(path) writes the untransformed SVG markup to a new lowercase .svg; render() and exportPixels(width,height,int[]) apply global controls. exportPixels writes straight RGBA8 (unpremultiplied Cairo ARGB32) to exactly width*height*4 preallocated integers, compatible with RasterImage. No new dependencies. 37 smoke checks and independent XML/RGB assertions await Windows testing.

## Waveform import

importWaveform(width,height,float[] bounds,rgb,alpha) creates a new editable canvas containing one filled SVG path with a rectangle for each min/max amplitude pair. Bounds are finite, ordered and within [-1,1]; 1–4096 pairs. Canvas dimensions 1–4096. Positive amplitudes are at the top; each bucket has at least one SVG unit of height, including silence. Transparent background. Success replaces the document and resets controls; failure preserves it. Compatible with AudioBuffer.exportEnvelope. Native validation pending.

## Vector-to-3D silhouette

exportAlpha(width,height,int[] alpha) renders the current SVG with all global controls and writes row-major alpha values 0–255 into an exactly sized width*height array. Dimensions 1–4096; failure preserves output. For a 3D extrusion pass the mask (at most 256 per axis) to Model3D.createSilhouette. Works for imported and generated SVG, including holes and disconnected shapes. No new native dependency. This is raster-based approximation, not exact SVG curve tessellation.

## Raster-to-vector conversion

importPixels(width,height,int[] pixels) converts straight row-major RGBA8 pixels to editable SVG rectangles, merging horizontally adjacent pixels of identical RGBA and omitting fully transparent runs. Dimensions 1–4096, at most 4194304 pixels and 4096 nontransparent runs; exact array size width*height*4, components 0–255. Invalid input or excess complexity preserves the previous document and controls. Success replaces the document and resets controls. This is pixel-art vectorization, not contour tracing or photographic simplification. Compatible with RasterImage.exportPixels, including its current color controls. Rendering at original dimensions preserves opaque colors and alpha, subject to Cairo premultiplication rounding for translucent colors. No new dependency; native validation pending.

## Projected triangle import

importTriangles(width,height,float[] triangles) replaces the current document with editable filled polygons in supplied order. Seven floats per triangle: three XY pairs and integral packed RGB 0–0xffffff. Dimensions 1–4096, 1–4096 input triangles; finite coordinates within existing SVG limits. Zero-area triangles are omitted, and canvas clips out-of-bounds geometry. Success resets controls; failure preserves document and controls. Compatible with Model3D.projectTriangles; no new native dependency. Native validation pending.

## SVG-to-MIDI sonification

exportPitches(width,height,lowPitch,highPitch,alphaThreshold,scan,int[] pitches) renders the current SVG, including transforms and opacity, at the requested sampling resolution in memory. Straight RGBA8 is recovered using the same unpremultiplication as exportPixels. Weighted sRGB brightness maps to the inclusive MIDI pitch range 0–127; alpha below threshold 1–255 yields -1 (rest). Scan 0 row-major, 1 column-major, 2 serpentine. Dimensions 1–4096, at most 100000 samples, exact output array length width*height. Failure preserves output; SVG is unchanged. Compatible with MidiSequence.importPitches and RasterImage.exportPitches conventions. Sampling resolution and antialiasing affect results; this is creative sonification, not optical music recognition or direct path traversal. No new dependency. Native validation pending.

## SVG animation to video

exportFrame(width,height,backgroundRGB,int[] pixels) renders the current SVG with translation, scale, rotation and opacity, then composites Cairo premultiplied RGBA over an opaque RGB background. Output is row-major RGBA8 with alpha 255, suitable for VideoWriter.appendFrame. Dimensions 1–4096, at most 4194304 pixels, exact array length width*height*4, background 0–0xffffff. Invalid inputs leave output unchanged; document and controls are unchanged. Example animate_video.ck animates the existing controls at 25 fps and writes lossless MKV without intermediate files. This animates global transforms, not SVG path morphing or SMIL playback. No new dependencies. Native validation pending.

## Batch editable rectangle import

importRects(width,height,float[] rects) replaces the document with independent SVG rectangles from groups of six values x,y,width,height,packed RGB,opacity. Canvas dimensions 1–4096; up to 4096 rectangles, finite coordinates within +/-1000000, positive extents, integral RGB 0–0xffffff, opacity 0–1. Out-of-canvas geometry is clipped by the viewport. Empty array creates an empty canvas. Success resets controls; failure preserves document and controls. Compatible with MidiSequence.exportPianoRollRects. No new dependency. Native validation pending.

## SVG-to-audio sonification

exportAudioSamples(width,height,channels,float[] samples) renders the current SVG in memory including global transforms and opacity, recovers straight RGBA8 from Cairo premultiplied pixels, and maps one row-major pixel to one PCM frame. Mono is (2*weighted RGB luminance-1)*alpha; stereo is (R+G-1)*alpha and (B+G-1)*alpha, components normalized to 0–1. Transparent pixels are silent. Same mapping as RasterImage.exportAudioSamples. Dimensions 1–4096, max 4194304 pixels, channels 1 or 2, exact array length width*height*channels. Invalid input preserves output; document and controls unchanged. Pass samples to AudioBuffer.importSamples at a chosen sample rate. Example sonify_svg.ck uses stereo at 44100 Hz and attenuates before WAV export. This is creative pixel sonification, not reconstruction of encoded audio. No new dependencies. Native validation pending.

## Individual shape geometry

shapeType(index) returns rect, circle, line, polygon or path for generated shapes, or empty string on invalid index. shapeGeometrySize(index) returns the number of scalar values, or -1 for invalid/unsupported shapes. getShapeGeometry(index,float[] values) requires the exact array size; setShapeGeometry(index,float[] values) updates geometry transactionally without changing paint, order or global controls. Rect: x,y,width,height; circle: cx,cy,radius; line: x1,y1,x2,y2,strokeWidth; polygon: alternating x,y (6–8192 values, even). Existing coordinate and positive dimension limits apply. Polygon vertex count may change. Indices are zero-based and shift after removal. Generated waveform paths can be identified but not edited through this API. Arbitrary loaded SVG and setSvg remain renderable but not editable through these shape APIs; save writes ordinary SVG, not an editable native model. Native validation pending.

## Individual shape transforms

getShapeTransform(index,float[6]) and setShapeTransform(index,float[6]) read/replace the SVG affine matrix [a,b,c,d,e,f], mapping (x,y) to (a*x+c*y+e,b*x+d*y+f). Identity is the default. translateShape(index,dx,dy), rotateShape(index,degrees,pivotX,pivotY) and scaleShape(index,sx,sy,pivotX,pivotY) precompose operations in canvas coordinates, independently of global rendering controls. Negative scale factors allow reflection. resetShapeTransform(index) restores identity. Matrix coefficients are finite within +/-1000000, absolute determinant at least 1e-12; incremental scale magnitudes 0.001–64, angle magnitude <=1e9 degrees. Invalid operations preserve state. Geometry queries remain untransformed. SVG save retains individual transforms, while global controls remain render-only as before. Generated paths are supported; arbitrary loaded SVG remains read-only for shape APIs. Native validation pending.

## Individual shape styles

getShapeStyle(index,float[6]) and setShapeStyle(index,float[6]) read/replace [fillRGB,fillAlpha,strokeRGB,strokeAlpha,strokeWidth,opacity]. RGB is an integral packed 0–0xffffff or -1 for no paint; alpha values are 0–1; width is positive and at most 1000000. setShapeFill(index,rgb,alpha), setShapeStroke(index,rgb,alpha,width), setShapeOpacity(index,alpha) update only the indicated properties. Lines require fillRGB=-1; their stroke width is shared with the line geometry API. Defaults match generated SVG (no stroke for filled shapes, no fill for lines, object opacity 1). Invalid operations preserve state and output arrays. Shape opacity multiplies paint opacity and global rendering opacity; it is applied to the combined shape, not each paint independently. Geometry, transforms and ordering are preserved; SVG export retains paint attributes. Generated shapes only; imported arbitrary SVG remains renderable. Native validation pending.

## Structural groups and stacking order

moveShape(from,to) moves a top-level item to the final zero-based index; later items paint above earlier items. duplicateShape(index) makes an independent copy immediately after the original and returns its new index or -1. groupShapes(first,count) replaces a contiguous range of at least two items with an SVG group and returns its index or -1. groupSize(index) returns the direct child count or -1; ungroupShape(index) replaces a group with its children in the same order and returns the number restored or -1. Groups may nest up to 16 levels; the 4096-node cap includes groups and descendants. shapes() counts top-level items; shapeType returns g for groups. Groups are structural only in this version: individual geometry, style and transform APIs reject groups; ungroup to edit children. Existing child styles and transforms remain intact. All edits are transactional; SVG export preserves hierarchy. Ordinary SVG load remains renderable but not editable. Native validation pending.

## Editable SVG persistence

loadEditable(path) and setEditableSvg(svg) explicitly adopt a bounded SVG subset into the editable model. Ordinary load/setSvg remain unchanged. Supports generated rect/circle/line/polygon, waveform path and structural groups, matching integer canvas dimensions and viewBox, explicit solid paints and affine matrices. Only self-closing leaves, attribute-free groups, whitelisted attributes and simple generated path commands are accepted; no CSS, external resources, entities, gradients, arbitrary path editing or general SVG DOM. Rejects unsupported documents rather than silently dropping elements. Existing 16 MiB, 4096-node and 16-level limits apply; successful adoption resets global controls, failure preserves existing state. Save remains ordinary SVG. Native validation pending.

## Editable document property persistence

VectorImage.save preserves title, description, FPS and duration in bounded data-ck attributes on generated editable SVG. loadEditable/setEditableSvg recover these values; legacy editable SVG defaults to empty metadata, 24 FPS and zero duration. Invalid metadata is rejected without replacing the document. Opaque SVG load/save still preserves source markup rather than injecting metadata. No overwrite by default. No new dependency.

## Parametric primitives

New ellipse, rounded rectangle and radial polygon creations retain parameters. primitiveKind(index) returns 0, 1, 2 respectively, or -1; getPrimitive(index,float[]) and setPrimitive(index,float[]) use [x,y,rx,ry], [x,y,width,height,rx,ry], or [x,y,outer,inner,vertices,degrees]. Existing shape types and rendering remain unchanged. Parameters survive editable SVG round-trip; legacy shapes without metadata remain ordinary paths/polygons. Manual geometry editing or primitiveToPath detaches parametric state. No new dependency.

## Closed path node editing

removePathNode accepts initial node 0 when at least two explicit segments remain before removal. splitPathSegment accepts the implicit nonzero closing edge at index pathSegments(index,subpath) for closed paths. Tangent operations on closed endpoints materialize the closing line when necessary, preserving the remaining Z closure. Node modes remain one-shot operations; persistent constraints are not included in this increment.

## Persistent node modes

setPathNodeMode(index,subpath,node,mode) stores corner (0), smooth (1) or symmetric (2). pathNodeMode returns the mode or -1 for invalid input. Constrained tangents update the opposite handle; moving a constrained node translates its handles. Explicit coincident closing endpoints move together. Modes persist in editable SVG. Topology-changing edits clear modes conservatively rather than reindexing them; applyPathNodeMode remains a one-shot operation and clears the selected persistent constraint. No new dependency.

## Hierarchy names

nodeName(int[] path) and setNodeName(int[] path,string name) read and update a bounded UTF-8 name on editable hierarchy nodes. Empty clears it; names need not be unique. Locked nodes and descendants of locked layers cannot be renamed. Names survive editable SVG, duplication and group/layer conversion. Layer state changes preserve unrelated opening-tag attributes; conversion to a group still removes layer-only visibility, lock and timing. No new dependency.

## Local hierarchy transforms

setNodeLocalTransform/getNodeLocalTransform/getNodeWorldTransform take an int[] hierarchy path and six float matrix values [a,b,c,d,e,f]. Local matrices apply to groups, layers and leaves; world matrices compose static ancestors in SVG order. Legacy getNodeTransform remains leaf-only; transformNode/resizeContent preserve legacy leaf baking for groups without a local transform and compose an explicit group matrix when present. Editable SVG persists group matrices. Static ungroup bakes the group matrix into direct children; animated transformed subtrees are rejected conservatively. World matrices do not sample keyframes. Transfer retains local coordinates, not world pose. No new dependency.

## Animated paint

setNodeCurve(path,property,file) now supports fill RGB channels 6–8, fill alpha 9, stroke RGB channels 10–12, stroke alpha 13 and stroke width 14. RGB is interpolated per channel in sRGB byte space and clamped/rounded at sampling; alpha is clamped to [0,1], width must remain positive. Curves persist in editable SVG and participate in sampled rendering. Color curves override the corresponding static paint, including gradient paint. Groups, instances and images reject paint curves; lines reject fill curves. Native Lottie/TGS and Android exporters reject paint curves rather than silently flatten them. No new dependency.

## Animated gradients

setGradientCurve(path,target,stop,property,file) attaches a scalar curve to one node's gradient. target 0=fill,1=stroke; stop=-1 selects geometry (linear x1,y1,x2,y2 or radial cx,cy,r); nonnegative stop selects offset/R/G/B/alpha (0–4). Empty file removes that curve. Sampling creates private temporary gradient definitions per expanded node/frame; shared original definitions stay unchanged. SVG persists node curves; sampled SMIL and raster exports use temporary resources. Stop offsets are clamped and kept nondecreasing; degenerate geometry rejects sampling. Static resource topology edits can invalidate curves and require clearing/reassigning them. No new dependency.

## Independent radial focus

getGradientFocus(index,target,float[2]) and setGradientFocus(index,target,float[]) support normalized independent focal coordinates on radial gradients. Empty input restores center-following focus. Existing three-element radial geometry is unchanged. Copy-on-write, editable SVG and sampled rendering preserve focus; setGradientCurve with stop=-1/property 3 or 4 animates focal x/y.

## Mask parameter curves

setMaskCurve(path,property,file): 0 animates mask path opacity, 1 animates grayscale luminance (ordinary masks only). Empty file removes a curve. Clip paths do not support paint parameters. Inverted masks support opacity curves, not luminance curves. Sampled rendering and SMIL use private temporary definitions; editable SVG preserves curves. Clear curves before replacing a mask. Geometry animation is a separate increment.

## Mask geometry animation

setMaskMorph(path,targetPath,curveFile) interpolates the original mask path to a compatible canonical M/L/Q/C/Z target using a normalized scalar curve. Empty target and file clear the morph. Compatible topology is required. Works with clip paths, alpha/luminance and inverted masks; combines with mask paint curves, persists in editable SVG, and participates in sampled export. Replacing or clearing the static mask clears its animation. Inversion retains geometry morphing but clears paint curves because their semantics change.

## Non-destructive modifier chain

setPathModifiers(path,modifiers) accepts up to 16 consecutive five-number records [kind,a,b,c,samples]. Kind 0 trim(start,end,offset), 1 zigzag(amplitude,teeth,0), 2 offset(distance,miterLimit,0), 3 inflate(amount,0,0). Empty array removes chain. Evaluation in order at sampled rendering/SMIL, original path and static export unchanged. Editable SVG retains chain. Existing destructive APIs share geometry helpers. Invalid evaluated geometry rejects sampling. Parameter animation follows separately.

### Animated path modifier parameters

`setModifierCurve(int[] path, int modifier, int property, string file)` assigns a shared scalar keyframe curve to a zero-based modifier in the non-destructive chain. Property 0/1/2 correspond to a/b/c: trim start/end/offset; zigzag amplitude/teeth (rounded); offset distance/miter; inflate amount (0 only). Empty file clears the curve. Replacing the chain clears all modifier curves. Editable SVG preserves the curves; timed sampling evaluates them before applying the chain. Invalid sampled combinations or geometry fail rather than modifying the source. Samples remain fixed.

### Non-destructive repeater

`setRepeater(int[] path, int copies, float[] params)` stores a live repeater on the source node. The original plus 1–255 additional copies are rendered by timed sampling; parameters are dx, dy, rotation degrees, scale ratios x/y, anchor x/y. `setRepeater(path, 0, empty)` removes it. Copies use a parent-space affine wrapper around the sampled subtree; editable SVG preserves the metadata, and static SVG rendering still shows the original. Expansion is bounded by the temporal node/size limits. Locked subtrees cannot be edited. Animation of repeater parameters is a subsequent increment.

### Repeater animation

`setRepeaterCurve(int[] path, int property, string file)` attaches a scalar keyframe curve to an existing live repeater. Property 0 is additional copy count (rounded, 0–255); properties 1–7 are dx, dy, rotation, scale x/y, anchor x/y. Empty file clears the selected curve. Replacing or removing the repeater clears all its curves. Invalid sampled transforms fail without altering source; editable SVG and timed sampling preserve curves.

### Temporal path morphing

`setPathMorphCurve(int[] path, string target, string file)` binds a scalar 0–1 keyframe curve and a compatible target path to the editable source. Both strings empty clear it. Sampling interpolates M/L/Q/C/Z geometry before path modifiers and repeating, without altering the editable source. SVG round-trip preserves the binding. Source and target require identical subpath/segment topology; incompatible subsequent geometry edits can invalidate sampling. Static rendering remains the source geometry. Mask morphing shares the interpolation helper.

### Custom temporal Bezier handles

Curve files accept optional six fields after the mode: `enterActive enterX enterY exitActive exitX exitY` (flags 0/1, X normalized 0–1, Y bounded and may overshoot). Legacy three-field lines remain valid. All vector curve bindings preserve these handles in editable SVG. Lottie serializes temporal controls; Android animated vector rejects custom handles rather than exporting linear motion. Sampled SMIL uses the shared evaluator.

### Motion paths

`setMotionPath(int[] path, string trajectory, string file, int orient, int samples)` binds a single continuous SVG subpath and normalized 0–1 progress curve to a node. Progress is measured by sampled arc length, orient 1 follows the segment tangent (outgoing at corners), orient 0 translates only; samples 2–128 per curved segment. Translation and optional rotation act in parent coordinates before existing transforms. Both strings empty remove the binding. Editable SVG preserves the metadata, timed sampling and sampled SMIL use it; static rendering remains unchanged. Other exporters do not yet implement motion paths.

### Hierarchical precomposition

`precomposeNodes(int[] parent, int[] selected)` snapshots an arbitrary nonempty selection of siblings in original document order. Empty parent selects the root. Duplicate or invalid indices and locked hierarchies are rejected. The source remains unchanged; the new composition is in parent-local coordinates and can be instantiated with existing timing controls. Returns its ID or -1.

### Integration recovery

`textFont(index)` returns the stored font family (empty on failure). `getTextTypography(index, float[] values)` fills exactly five values: size, weight, italic flag, local x, local y. `setTextPosition(index,x,y)` regenerates the outlines at the new local position. `setImageRect(index,x,y,width,height)` changes the embedded image geometry without replacing its pixels.

`detectTracePalette(int[] pixels,int alphaThreshold,int[] colors)` returns the number of exact visible RGB colors written, up to the output capacity (1–256); frequency descending, RGB ascending on ties, unused entries -1; invalid input returns -1. Pass only populated entries to tracePixels. No adaptive quantization.

`shiftSelection(int[] indices,float dx,float dy)` translates distinct root objects atomically. `renderSelectionAt(path,width,height,seconds,int[] indices)` renders selected root objects in document order, without changing the source or overwriting files. `checkExport(format,fps,duration)` dry-runs android, android-animated, lottie or tgs; returns 1 on compatibility and 0 otherwise, without writing files. No detailed diagnostic yet. External image links and remaining resource/tracing/export capabilities are not covered by this increment.

## GLX integration recovery — macro-PR #395

The following VectorImage APIs extend existing features without new dependencies:

- `getImageRect(int index, float[4] values)` reads the SVG placement rectangle (x, y, width, height) of an embedded image.
- `getEmbeddedImageSize(int index, int[2] size)` reads the original intrinsic PNG pixel dimensions, independent of SVG placement. The stored resource must be a valid embedded PNG. Invalid indices, output lengths, or images return 0 without changing the output.
- `importEmbeddedPng(string path, float x, float y, float width, float height)` and `replaceEmbeddedPng(int index, string path)` insert or replace validated local PNG bytes. Replacement retains the image's existing SVG rectangle and other attributes; operations are transactional and do not follow remote URLs.
- `traceColorFrequency(int[] rgba, int rgb, int alphaThreshold)` counts exact RGB matches among pixels with nonzero alpha meeting the threshold. Input is straight RGBA8, threshold is 0–255; invalid inputs return -1.
- `getSharedColor(int id, float[2] values)` returns packed RGB and alpha for a two-stop uniform shared-color resource. It does not mutate the resource.
- `exportDiagnostic(string format, float fps, float duration)` reports exporter compatibility as a textual reason, including `ok`, `unknown-format`, `invalid-document`, `invalid-canvas`, `invalid-duration`, `unsupported-content`, `unsupported-content-or-timing`, `compression-failed`, or `size-limit` when applicable.
- `exportSelectionPixelsAt(int width, int height, float seconds, int[] indices, int[] pixels)` renders only selected distinct top-level objects at a sampled time, into exactly width*height*4 straight RGBA8 values. Invalid selection, time or output size returns 0. The source document remains unchanged.

All operations are synchronous and not real-time safe. Image placement, original pixel size, and selection output are deliberately separate concepts. The regression group `vector-integration-recovery-next` contains 59 ChucK assertions and belongs to both Local and Full manifests. Execute the Windows Local mode from the repository root to validate the compiled chugin; registration alone does not establish a PASS.

## Trace contour recovery (GLX-22.10/.14)

`traceContours(width,height,pixels,palette,mode,alphaThreshold,invertAlpha,tolerance,minArea,outputRGB,expand,smoothing)` extends `tracePixels` with clipped Manhattan expansion of 0–16 pixels and quadratic corner rounding (0–0.5 fraction of neighboring edge length). Expansion preserves already assigned pixels; equal-distance ties follow row-major seed and fixed neighbor order. Area filtering occurs after expansion. Rounding is local, not topology-aware curve fitting; complex outlines can exceed the existing command limit. Zero expansion and smoothing preserve legacy behavior. No dependencies added. 19 regression checks registered; Windows validation pending.

## Shared and linked PNG recovery (GLX-21.02, GLX-23.08/.10)

- `updateSharedGradientGeometry(resource, geometry)`: update normalized linear/radial geometry globally, preserving stops, IDs and radial focus. Reject invalid or degenerate geometry and locked documents.
- `createSharedPng(path,width,height)`: return a composition resource ID (or -1); reuse `addCompositionInstance` and existing instance transforms. Shares the 16-entry composition budget.
- `replaceSharedPng(resource,path)`: replace PNG in a composition containing exactly one embedded image; preserve geometry and instances. Reject locked documents and invalid files.
- `importLinkedPng(path,x,y,width,height)`: embed a validated PNG snapshot and retain the original UTF-8 path as SVG I/O metadata. Relative paths resolve against the process working directory, not SVG location. No automatic external resource loading.
- `refreshLinkedPng(index)`: explicitly reread the associated local file, retaining previous snapshot on failure.
- `linkedPngSource(index)`: return recorded path or empty string.
- `relinkPng(index,path)`: atomically associate and import a different PNG; empty path detaches an existing association without changing its pixels. Existing embedded replacement APIs retain the source association; use relinkPng to change or detach it. Refresh only trusted document sources.

56 regression checks for these methods, plus 19 contour checks; Windows runtime validation pending. No additional dependencies or CI.

## Font and interoperability recovery (GLX-23.09/.12, GLX-26, GLX-27)

- `replaceSharedFont(oldFamily,newFamily)`: regenerate editable text outlines matching the family in shapes, nested groups and composition definitions; returns number changed or -1 on failure. Uses installed fonts and existing Pango resolution, not a separate font registry.
- `importVectorEmoji(path,x,y,width,height)`: import local SVG compatible with the editable parser as a positioned group; rejects resource definitions, raster images and use instances. No online catalog.
- `exportDiagnostic` / `checkExport`: add svg, png, smil, gif, webp and sequence preflight at document dimensions; endpoint sampling is not full encoder validation.
- `exportFrameAt(width,height,background,time,pixels)`: sample at seconds, composite over packed RGB background, output opaque RGBA suitable for VideoWriter.appendFrame.
- Lottie/TGS: static absolute M/L/Q/C/Z paths (including subpaths), native linear independent XY scale via merged key times. No native path morph or nonlinear scale in this increment.
- Android Vector Drawable and Animated Vector Drawable: static object opacity multiplied into a single visible paint; simultaneous visible fill and stroke with partial object opacity remain unsupported.

42 new smoke checks plus JSON, gzip, XML and video-file assertions. Local retains the 75 pending checks from #397. No new dependencies or CI. Windows validation pending.

## Final GLX consolidation

Native Lottie/TGS and Android exports reject sampled-only modifier, repeater, motion path and morph bindings instead of silently dropping them. Sampled exports remain available. Diagnostics now include spritesheet (existence of a feasible grid at document dimensions) and video (integer 1–120 fps, opaque frame size limit, at most 4096 frames for preflight); neither guarantees encoder success. Linked PNG detach removes only its metadata; embedded replacement retains the association and respects locks. Local reset after 117/117 validated checks. 35 new smoke checks; native Windows validation pending.
