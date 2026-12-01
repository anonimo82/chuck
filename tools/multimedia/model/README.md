# ModelIO (experimental)
Optional native Chugin using Assimp. Install libassimp-dev, pkg-config and a C++17 compiler on Linux, or assimp and pkg-config on macOS. Run make in this directory. Windows build pending. Requires matching ChucK DLL API 10.2.

- ModelIO.valid(path): 1 on successful import, otherwise 0.
- ModelIO.meshes(path): number of meshes, or -1 on failure.
- ModelIO.vertices(path): total mesh vertex count, or -1 on failure.
- ModelIO.convert(source, destination): 1 on successful export, otherwise 0.

Allowed inputs: OBJ, FBX, glTF, GLB, Collada, STL, PLY, 3DS, OFF, X3D.
Mapped outputs: OBJ, FBX, glTF, GLB, Collada, STL, PLY, 3DS, X3D.
Actual importer/exporter availability depends on the installed Assimp version and build. Conversion may lose materials, animation, textures or other data. Destination must be in a new directory whose parent already exists (e.g. converted/model.obj); exporters can create sidecars. Failed exports may leave partial files in that directory. Only use trusted local assets. No geometry arrays or direct ChuGL scene integration yet. Synchronous offline operations, not real-time safe.

Build and runtime tests pending.

## Persistent Model3D

`destination.copyFrom(source)` replaces a destination with an independent
in-memory copy and returns 1 on success. It preserves scene data, model
controls, sampled pose, playback state and imported-versus-generated behavior.
Null or unloaded sources return 0 and leave the destination unchanged.
Copying a loaded model onto itself succeeds without changes. Embedded
resources are copied with the scene. External texture paths still refer to
the original files. This operation is synchronous and applies to Model3D
data. A ChuGL bridge bound to the destination must be rebound after copying.

`destination.copyMeshFrom(source, meshIndex)` replaces the destination
with one independently editable static triangle mesh in mesh-local
coordinates. It copies geometry, vertex attributes and the selected
material, remapped to index zero. The destination starts with identity
controls and one root node. Hierarchy, node transforms and scene animation
stay with the source. Embedded textures are copied with their original
indices, up to 256 textures and 64 MiB combined. External texture paths
retain their original directory. The maximum is one million vertices and
one million faces. Invalid selections, skinned meshes and morph meshes
return 0 and preserve the destination. Self-copy can isolate a mesh in
place. The operation is synchronous.

```chuck
@import "ModelIO";
Model3D model;
if(model.load("input.obj")) {
    2.0 => model.x;
    45.0 => model.rotationY;
    1.5 => model.scaleX;
    1.5 => model.scaleY;
    1.5 => model.scaleZ;
    <<< model.save("exported/model.glb") >>>;
}
```

Each instance retains an independent Assimp scene. load(path) replaces the scene and resets controls only on success. loaded(), meshes(), vertices(), reset(), clear(), save(path) are available; counts return -1 when unloaded. Nine float getter/setters: x/y/z (model units), rotationX/Y/Z (degrees, right-handed), scaleX/Y/Z (positive factors 0.0001–10000). Translation and angle inputs are limited to +/-1e9. Defaults are zero translation/rotation and unit scale. Invalid setters return NaN without altering previous values. Export deep-copies the scene and adds a parent node with matrix T * Rz * Ry * Rx * S, preserving the source root and its animation channels structurally; actual exporter fidelity varies. Transforms are about the scene origin, not its bounding-box center. No mesh editing, animation sampling, or ChuGL integration yet. Export requires a new directory as for ModelIO.convert; failed exports may leave partial files. Synchronous offline operations. No KeyframeIO dependency; any numeric source can drive the properties. Twenty-nine new smoke checks and independent OBJ vertex assertions await execution.

## Procedural meshes

`createIcosphere(radius, subdivisions)` replaces the model with a
centered, indexed icosphere. Radius is in model units from 0.0001 to
1e9. Subdivision levels 0–7 produce `20 × 4^level` faces and
`10 × 4^level + 2` vertices. Adjacent triangles share edge midpoints.
The mesh has outward winding, unit radial normals and the default
material. It starts without UVs. Invalid inputs preserve the model.

For the other renderable primitives, reuse ChuGL CubeGeometry,
SphereGeometry, CylinderGeometry, TorusGeometry and PlaneGeometry.
A subdivided PlaneGeometry supplies a grid. A capped cone can be built
with `CylinderGeometry(0.0, 1.0, 2.0, 12, 1, 0, 0.0, 2*pi)`.
The `model-primitives` test group enables the optional ChuGL primitive
probe when `CHUGL_CHUGIN_DIR` is set.

Model3D.createMesh(float[] xyz,int[] triangles) replaces the model with one indexed triangle mesh, default material and identity transform. XYZ triples contain finite coordinates within +/-1e9; indices are zero-based and distinct within each face. Limits: one million vertices and triangles; geometric degeneracy is not tested. createBox(width,height,depth) creates a centered box with eight vertices and twelve outward-facing triangles. Both operations are transactional and reset controls on success. meshVertices(mesh), faces(mesh), vertexAt(mesh,index,axis), faceSize(mesh,face), faceIndex(mesh,face,index) inspect local mesh geometry. setVertex(index,x,y,z) edits generated meshes only. exportVertices(mesh,float[]) and exportTriangles(mesh,int[]) copy to exact-sized preallocated arrays; triangle export rejects nontriangular faces. Existing save applies global transforms and requires a new output directory. No generated normals, UVs, skin weights or multiple meshes yet. No new dependencies. 31 new checks and independent OBJ assertions await Windows testing.

## Procedural mesh editing

`createPolygonMesh(xyz, faceSizes, corners)` creates one editable mesh
with triangles, quads or n-gons. `faceSizes` contains one corner count per
face. `corners` concatenates the zero-based vertex indices in winding
order. Each face has 3–4096 distinct vertices. Limits are one million
vertices and faces and three million corners. Coordinates use the same
limits as `createMesh`. This validates topology indices and buffer sizes.
The caller supplies valid polygon geometry and winding.

`setFaceIndices(mesh, face, corners)` replaces one generated face while
preserving its index, mesh vertices, UVs, materials and other vertex
attributes. A successful edit invalidates normals and tangents. Both
mutators return 1 on success and preserve the model on rejection.

`edges(mesh)` counts unique face edges, or returns -1 on failure.
`exportEdges(mesh, output)` writes exactly two indices per edge, with
each pair sorted and pairs in first-occurrence face order. Imported and
generated topology are supported, with a limit of three million corners.
An invalid output array preserves its contents. The existing
`exportTriangles` requires triangular faces.

`fillFace(mesh, indices)` appends one editable face to a generated mesh
using existing vertex indices in boundary order. The last index connects
back to the first. The contour must be simple and planar, and may be
concave. The method returns 1 on success and invalidates cached normals.
It returns 0 on failure and leaves the mesh unchanged.

`duplicateFaces(mesh, faces)` appends copies of the selected faces of a
generated mesh in the supplied order. The copies use new vertex indices
and retain shared vertices within the selection. Vertex attributes and
skeletal weights are copied. The method returns 1 on success and 0 for
invalid selections or unsupported meshes, leaving the mesh unchanged
on failure.

`connectFaceVertices(mesh, face, startVertex, endVertex)` splits a simple
planar face of a generated mesh along an internal diagonal. Supply two
nonadjacent mesh vertex indices on the face. The first boundary path
replaces the original face and the opposite path is appended. Both keep
the original winding and reuse the existing vertices and their attributes.
The method returns 1 on success and 0 on failure, leaving the mesh unchanged
on failure.

`extrudeFace(mesh, face, offset)` moves a copy of one simple planar face
by a mesh-local `vec3` with a nonzero normal component. `insetFace(mesh,
face, distance)` offsets the edges of one strictly convex planar face
inward by a positive mesh-local distance. Both methods replace the
original face with a cap, append side quads and copy UVs and vertex colors
to the new vertices. They operate on generated, unskinned meshes and
invalidate cached normals and tangent data on success. They return 1
on success and leave the mesh intact when returning 0.

`bridgeLoops(mesh, startLoop, endLoop)` joins two disjoint boundary loops
in a generated mesh with one quad per pair of boundary edges. Pass
equally sized arrays of existing vertex indices in matching order, with
each loop implicitly closed. Each loop must follow edges incident to one
face. The method orients the new faces against the existing boundaries
and requires simple planar quads. It returns 1 on success and invalidates
cached normals and tangents. It returns 0 on failure and leaves the mesh
unchanged.

`triangulateMesh(mesh)` replaces the faces of a generated mesh with
triangles using the same tessellation as `exportTriangulatedIndices`.
Existing vertex indices and attributes are retained.
`subdivideMesh(mesh)` tessellates a generated unskinned mesh and divides
each triangle into four, sharing the midpoint of each indexed edge with
adjacent triangles. It interpolates UVs and colors at the midpoints and
invalidates normals and tangents. Both methods return 1 on success and
return 0 without changing the mesh on failure.

`quadrangulateMesh(mesh)` subdivides each face into quads using edge
midpoints and the face center. Input faces must be simple and planar,
with the center strictly inside the inward half-plane of every edge.
`subdivideCatmullClark(mesh)` uses the same quad connectivity and applies
Catmull–Clark position weights, including the boundary rule.
Both operate on generated unskinned meshes, retain shared indexed edges,
linearly interpolate UVs and colors, and invalidate normals and tangents.
Both return 1 on success and 0 on failure without modifying the mesh.
Catmull–Clark can produce nonplanar quads. For display, the ChuGL bridge
projects those quads and uploads triangles while keeping the source faces.

`mergeVertices(mesh, target, sources)` merges selected vertices into the
target position and attributes, compacts vertex indices, and invalidates
normals and tangents. `weldDuplicateVertices(mesh)` merges vertices that
have identical positions and stored attributes, keeping the first vertex
of each set and preserving UV seams and stored normals.
Both operate on generated unskinned meshes and return the number of
vertices removed, or -1 on failure. Collapsed faces are removed, and a
merge that would remove every face or leave a repeated corner in a
surviving face fails without modifying the mesh.

`dissolveEdge(mesh, firstVertex, lastVertex)` joins the two faces incident
to an interior edge of a generated mesh. Their winding must be consistent
and the combined boundary must be a simple planar polygon. The result
replaces the earlier face and retains vertex indices and attributes.
The method returns 1 on success and 0 on failure without editing the mesh.

`simplifyPlanar(mesh)` runs one deterministic pass of the same operation
over eligible interior edges. Each original face participates in at most
one merge per pass. Vertices and their attributes are retained. The
result is the number of faces removed, or -1 on failure without editing
the mesh.

`projectTopology(mesh, surface, surfaceMesh, maximumDistance)` projects
each vertex of a generated unskinned guide mesh to the nearest point on
a separate surface mesh. Both meshes use the same mesh-local coordinate
frame. Guide connectivity, UVs and vertex colors are retained. Normals
and tangents are invalidated on success. The method returns 0 without
changing either mesh if a vertex exceeds the distance, a projected face
degenerates, or the search exceeds eight million vertex–triangle pairs.
It returns 1 on success.

`sectionPlane(mesh, origin, normal, segments)` returns the number of
segments where a mesh intersects a mesh-local plane. Pass an empty array
to query the count, or exactly six floats per segment to receive its two
XYZ endpoints. Fully coplanar triangles and point contacts are omitted.
`bisectPlane(mesh, origin, normal)` splits the intersected triangles of
a generated unskinned mesh, keeping both sides connected along shared
cut vertices. It returns the number of split triangles and interpolates
UVs and colors. A successful split replaces polygon faces by tessellated
pieces and invalidates normals and tangents. Both methods use a
`1e-6` mesh-unit on-plane tolerance and return -1 on failure.

`intersectCutter(mesh, cutter, cutterMesh, cutterFace, segments)`
clips the section segments to a convex planar face of a separate cutter
mesh in the same local coordinate frame. It uses the same count and
array conventions as `sectionPlane`.
`cutWithGeometry(mesh, cutter, cutterMesh, cutterFace)` bisects the
target using that cutter face if the face covers all split segments.
A partial cut returns -1 and leaves both meshes intact. Cutter faces
can have up to 64 corners.

`bevelEdge(mesh, firstVertex, lastVertex, radius, segments, profile)`
bevels one interior edge of a generated unskinned mesh. Both endpoints
must meet three consistently connected faces. Radius is the setback
along each neighboring edge. One to 64 segments follow a quadratic
profile with a strength greater than 0 and at most 1, where 1 places
the control point at the original edge. Endpoint UVs and colors are
copied to the new rows, and normals and tangents are invalidated.
The method returns 1 on success and 0 on failure without editing the mesh.

`solidBooleansAvailable()` reports whether ModelIO was built with
Manifold. CMake detects the installed backend by default, with
`MULTIMEDIA_SOLID_BOOLEANS=OFF` available to disable it. On MSYS2 UCRT64
install `mingw-w64-ucrt-x86_64-manifold` and its
`mingw-w64-ucrt-x86_64-tbb` runtime to enable the backend.

`solidBooleanFrom(sources, meshes, operation)` combines two to sixteen
closed, outward-wound, unskinned meshes in the same mesh-local coordinate
frame. The operation is 0 for union, 1 for intersection, 2 for subtracting
the remaining operands from the first, or 3 for symmetric difference.
The result uses one generated triangle mesh with a default material and
computed normals. Channel-zero UVs and colors are carried through, with
zero UVs and white colors for operands that lack them. The method returns
1 for a populated result, 2 for a valid empty result that clears the
destination, and 0 on failure without modifying it.

`ModelIO.sampleBezier(controls, samples)` samples a cubic 3D Bézier
defined by four `vec3` control points. `ModelIO.samplePolyline(controls,
samples)` samples by distance along a 3D polyline, skipping zero-length
segments. `ModelIO.sampleNurbs(controls, weights, knots, degree, samples)`
samples a clamped rational B-spline of degree 1–8 at equal parameter
intervals. Provide one weight in `[1e-9, 1e9]` per point and
`controls.size() + degree + 1` nondecreasing knots.
All three methods include both endpoints. Size the output `vec3[]` to
2–65,536 samples. A failed call returns 0 and preserves the output.

`ModelIO.roundPolyline(controls, setback, segments, samples)` rounds
the interior corners of an open 3D polyline with quadratic Bézier arcs.
The setback is measured along each incident edge. Adjacent setbacks
must leave a positive length between arcs. For 1–64 segments per corner,
size the output to `2 + (controls.size()-2) * (segments+1)` samples.
`extrudeProfile(profile, offset)` creates a closed mesh from a simple
planar contour and an offset with a nonzero normal component. The
contour closes implicitly and may repeat its first point at the end.
The operation uses the existing face extrusion to build the side quads
and cap. Failures preserve the output array or destination mesh.

`triangulatedFaces(mesh)` returns the expected triangle count from face
sizes, or -1 for unsupported topology or counts. Pass exactly three
indices per expected triangle to `exportTriangulatedIndices`. It handles
triangles and simple planar polygons, including concave faces, and uses
only original vertex indices in their original winding. Nonplanar,
self-intersecting and degenerate polygons, plus excessive triangulation
work, cause failure without changing the output or mesh. Limits are
4096 corners per face and one million triangles per buffer.

`exportComputedNormals(mesh, output)` computes area-weighted normals from
the triangle buffer and writes exactly three floats per vertex. The mesh
and its stored attributes are left intact. `computeNormals` stores the
same result on an editable mesh.
The index and computed-normal exports accept an optional third argument.
A nonzero value also permits nonplanar quads whose dominant-plane
projection is simple. Triangle indices still refer to the original
3D vertices, and normals use the resulting 3D triangles.

`ModelIO.composeTransform(translation, rotation, scale, pivot, matrix)`
writes a row-major 3×4 affine matrix to exactly 12 floats. Rotation is a
quaternion in XYZW order. A finite nonzero quaternion is normalized.
For a point `v`, the result is `translation + pivot + R * S * (v - pivot)`.
Translation and pivot use mesh-local units.

`ModelIO.multiplyTransforms(left, right, matrix)` composes two matrices
in that layout. Points undergo `right` first and then `left`. The output
may alias an input. Both utilities return 1 on success and 0 without
writing on failure. Matrix entries must be finite and within ±1e9.

`ModelIO.relativeTransform(world, parent, values)` computes
`inverse(parent) * world` from two affine matrices in the same layout.
It returns 1 and writes ten local TRS values (translation XYZ, quaternion
XYZW, scale XYZ) when the result can be represented as TRS. Invalid
matrices, singular parents and shear return 0 and preserve the output.

`exportTransformedVertices(mesh, matrix, vertices)` applies the matrix
to rest mesh-local positions, for an imported or generated mesh of up to
one million vertices. Pass exactly three output floats per vertex. The
method preserves source vertices and shading attributes, and leaves the
output unchanged on failure. To edit generated geometry in place, use
`transformMesh(mesh, matrix)`, which invalidates normals and tangents.

addMesh(float[] xyz,int[] triangles) appends an indexed triangle mesh to a generated scene and returns its zero-based index or -1. Maximum 256 meshes, one million total vertices and one million total triangles. setVertex(mesh,index,x,y,z) edits a specific generated mesh; existing setVertex(index,x,y,z) still edits mesh zero. transformMesh(mesh,float[] matrix) applies a row-major 3x4 affine matrix to local vertex positions. Both invalidate normals and tangents. computeNormals(mesh) calculates area-weighted smooth unit vertex normals from triangle winding; fails without changing existing normals if any vertex has zero net normal. hasNormals(mesh) and exportNormals(mesh,float[] xyz) support imported and generated meshes. setUV(mesh,float[] uv) assigns channel-zero 2D coordinates (two values per vertex, no wrapping/clamping); exportUV(mesh,float[] uv) reads that channel in either scene type. UV changes invalidate tangents. Arrays must have exact lengths; all geometry edits apply to generated scenes only, preserving existing global model controls. No material editing, skeletal weighting or automatic UV unwrapping yet. No new dependencies. 43 new checks plus independent OBJ assertions await compilation and Windows testing.

`removeMesh(mesh)` deletes a static mesh from a generated scene without
clearing its nodes or materials. Remaining mesh indices and node
attachments are compacted. An animated scene or a mesh with skinning
or morph targets is rejected. Returns 1 on success and 0 otherwise.

## Materials, vertex colors and bind-pose skinning

addMaterial(name,r,g,b,opacity) appends a diffuse material (RGBA in [0,1]) and returns its index or -1. materials() counts materials; materialAt(mesh) reads the material index; assignMaterial(mesh,material) assigns it to a generated mesh. setColors(mesh,float[] rgba) and exportColors(mesh,float[] rgba) exchange vertex-major normalized RGBA in channel zero. setSkin(mesh,boneCount,float[] weights) creates a flat skeleton of identity child nodes and identity inverse bind matrices. Input is vertex-major dense weights, 1–64 bones, at most four positive influences per vertex, every vertex and bone must have a positive influence, normalized per vertex. Maximum 16 million entries; one skin assignment per mesh. bones(mesh) and exportWeights(mesh,float[] weights) read mesh-local bone order and weights including imported meshes. All new mutations are generated-scene only. This is a minimal bind-pose representation, not articulated hierarchy editing, animation, automatic weighting or deformation. glTF is the intended interchange format; other exporters may discard attributes. 39 new checks plus independent glTF structure assertions await Windows compilation/testing. No new dependencies.

## Generated skeleton hierarchy and poses

boneParent(mesh,bone) returns parent bone index, -1 for scene-root parent, -2 for invalid input. setBoneParent(mesh,bone,parent) reparents within the same generated skin (-1 means scene root), rejects cycles, preserves local rather than world transforms. setBonePose(mesh,bone,x,y,z,rotationX,rotationY,rotationZ) sets local translation and Euler rotation in degrees (T*Rz*Ry*Rx). resetPose(mesh) resets local matrices to identity but retains hierarchy. exportPosedVertices(mesh,float[] xyz) evaluates linear blend skinning in mesh-local space from original vertices, current bone hierarchy and inverse bind matrices; exact preallocated array length 3*vertex count. Original vertices and normals remain unchanged; global model controls are excluded. Generated identity bind poses only; use resetPose before exporting a rest-pose skeleton, or save current node transforms as a posed skeleton where supported. No animation tracks, custom bind matrices, posed normals, imported skeleton editing or real-time guarantee. 36 new checks and independent glTF hierarchy assertions await Windows compilation/testing. No new dependencies.

`ModelPlanarIK.solve(model, mesh, tip, target, bend, rootLimit, jointLimit)`
poses the two ancestors of a tip bone in a generated XY-plane chain.
The target is in the first joint's parent space. Use bend 1 or -1 to
choose the elbow direction and pass ordered local Z-angle limits in
degrees. Unreachable or out-of-range goals leave the pose unchanged.

`ModelTransformConstraints` applies constraints when called. Call it after
updating the target for each frame. `copyLocal` copies local position,
rotation, and scale with channel bits 1, 2, and 4. `follow` maintains a
world-space offset and `limitDistance` keeps the distance within an
inclusive range. `orient` aims the object's forward axis at the target
using a world-space up vector. `curvePosition` evaluates a
`ModelCurveDriver` on one local position axis.

`Model3D.solveIK(mesh, rootBone, tipBone, target, iterations, tolerance)`
solves a generated bone chain in 3D. The target is in model space.
The solver changes joint rotations, retains local translations and
publishes the pose only if the tip reaches the requested tolerance.
Use `ModelPlanarIK` when independent local Z-angle limits are required.
The `solveIK` overload with `float[] maxLocalDegrees` takes one angle
from 0 to 180 per rotating joint, ordered from the root to the tip's
parent. Each angle bounds the local rotation from the generated bind
orientation in any direction. A zero limit locks that orientation.
If the limits prevent convergence, the original pose is preserved.

## Skeletal animation clips

Load BVH motion through `Model3D.load` and sample its node animation with
`sampleAnimation`. `saveBvh(rootNode, clip, fps, path)` exports a
joint subtree and resamples its clip to a regular 1–240 FPS grid.
It writes local translation and Z/Y/X rotations for each joint,
using zero static offsets and zero-length End Sites. The clip must
have unit scale, and joint names must be distinct BVH tokens. The
destination must be a new .bvh file. Store reusable clips in ChucK
collections, and use `copyFrom` for independent playback instances.

The ChucK adapters `ModelCurveDriver.ck`, `ModelClipSchedule.ck`,
`ModelClipLibrary.ck`, and `ModelShapeKeys.ck` compose the existing
animation and mesh APIs.

- Use `KeyframeCurve` for insertion, deletion, duplication and Bezier
  handles. `ModelCurveDriver.sample` adds hold, linear extension, cycle
  and ping-pong modes (0–3). Override `modify` to combine the sampled
  value with a ChucK expression or seeded noise. `translate` writes
  the value to one explicit model translation axis.
- `ModelClipSchedule` adds clips to a `KeyframeSequence` or concatenates
  one at the end with `append`. `apply` samples up to two active
  entries at independent local times and blends them with the supplied
  weight. In an overlap, weight 0 selects the first entry and weight 1
  selects the next. Repeat, offset, and rate are set per entry.
- `ModelClipLibrary.add(name, model, clip)` keeps an independent snapshot
  of the source model, including its skeleton and animation channels.
  `sample(result, name, time, loop)` writes a sampled copy to `result`
  and `remove(name)` releases the stored snapshot.
- `ModelShapeKeys.relative` sums weighted positional deltas from a
  static base mesh, including facial and corrective targets supplied
  by the caller. `absolute` interpolates two neighboring target
  snapshots at the requested time. Targets use identical indexed
  topology. Output is an editable static mesh snapshot.

addAnimation(mesh,name,float[] times,float[] poses) creates an Assimp animation for a generated skinned mesh and returns its scene-wide clip index, or -1. Times are seconds, start at zero and increase strictly; 2–10000 keys. Poses are frame-major, then bone-major, with six values per bone (local XYZ translation, XYZ Euler rotation in degrees, same convention as setBonePose). All bones are keyed; scale remains identity. Duplicate names are rejected. Maximum 256 clips, 6 million pose values per clip. animations() reports scene clip count (-1 unloaded); animationDuration(index) reports seconds (-1 if invalid or unknown tick rate). sampleAnimation(index,seconds,loop) applies a generated clip to the bone nodes; loop=0 clamps, loop=1 wraps including negative times. Translation interpolates linearly and rotation uses normalized shortest-path quaternion interpolation. exportPosedVertices evaluates the sampled pose; rest vertices are unchanged. Call resetPose before saving to glTF/GLB to retain identity bind nodes; the clip channels are exported by Assimp where supported. Imported clips can be counted but not sampled. No real-time guarantee, automatic playback, scale tracks, or ChuGL integration. Build and runtime verification pending.

## Imported animation sampling

sampleAnimation also evaluates imported node animation channels using their native positive ticks-per-second rate and independent position, quaternion rotation and scale key grids. Each grid clamps to its endpoints; the clip itself clamps or loops as before. Imported transforms are held in a per-instance overlay; switching clips restores original transforms for unkeyed nodes, and resetAnimation() clears the overlay (imported scenes only). exportPosedVertices supports imported skinned meshes with a unique mesh attachment and unique bone node names, using inverse(mesh world) * bone world * inverse bind. Unweighted vertices retain rest coordinates. Ambiguous names, instanced meshes, singular mesh transforms, unknown tick rates and morph/mesh animation channels are rejected. Save exports the original imported scene and clips, not the sampled overlay. Assimp interpolation metadata and nonconstant channel extrapolation are not reproduced; no automatic playback. glTF round-trip smoke checks added; native validation pending.

## Blending and crossfades

`blendAnimations(int first, float firstSeconds, int second, float secondSeconds, float weight, int loop)` evaluates two clips at independent times in seconds and blends local translation and scale linearly and rotation by quaternion interpolation. Weight 0 selects the first pose; weight 1 selects the second. Both clips must have matching node channel sets. The loop flag applies to both clips. Invalid input leaves the current pose unchanged. Works with generated and imported clips; imported pose overlays remain separate from saved scene data. Advance weight from 0 to 1 in ChucK over a desired duration for a crossfade; no internal playback scheduler is provided.

## Posed normals

`exportPosedNormals(int mesh, float[] xyz)` writes normalized mesh-local shading normals after skeletal deformation, using the same joint transforms as exportPosedVertices and a weighted sum of per-joint inverse-transpose linear transforms. Translation does not affect normals; nonuniform scale is handled by the inverse transpose. Requires existing normals and skin weights; imported unweighted vertices retain their normalized rest normals. Singular joint transforms or zero-length resultant normals fail without changing the output array. Rest normals remain unchanged. This is a conventional skinning approximation, not a recomputation of geometric face normals or tangents. Generated and imported poses, including sampled and blended clips, are supported. Also restores the reserved-name fix from PR #65 (clipA/clipB).

## Optional ChuGL bridge

`ModelGeometryBridge.copyTrianglesToModel(geometry, destination)` takes a
snapshot of a ChuGL Geometry's CPU triangle-list buffers and creates an
editable Model3D. It uses all position and index data, independent of draw
count overrides. With an empty index buffer, each consecutive group of three
vertices forms one triangle. The conversion keeps UVs when present,
recomputes normals, and uses the default Model3D material and identity
transform. Pass geometry for a triangle list. Materials, scene transforms,
custom attributes and GPU-only data are outside this conversion. Returns 1
on success and preserves the destination on rejection. The same Model3D
vertex and triangle limits apply.

The `ModelGeometryBridge.ck` class transfers mesh-local geometry to a ChuGL Geometry without a native dependency. `bind(model,index)` uploads positions, normals, UVs (zeros if absent), and triangulated indices. Static polygon meshes without stored normals use temporary computed normals. Triangle-only meshes and skinned meshes require stored normals as before. Rebind after changes to polygon shape that can alter triangulation. `refresh()` updates positions and normals together after sampling a pose or blending clips; arrays are reused and topology/UVs remain static. Rebind after replacing the model, changing topology, skin assignment or UVs, even when counts match. Use one bridge per mesh and supply the desired scene transforms and material in ChuGL. This does not import scene hierarchy, materials, textures or automatic placement; CPU skinning is synchronous and not audio-thread safe.

From the model directory, with both chugins installed and discoverable, run `chuck chugl_animation.ck` for a self-contained bending strip or `chuck chugl_animation.ck:path/to/model.glb` for mesh zero of an imported model. The optional `chugl_bridge_test.ck` checks geometry transfer and pose updates (17 PASS expected; no window/frame loop required by the script). API signatures checked against upstream ChuGL source; compatibility with installed 0.3.1 alpha and graphical runtime remain unverified. These optional scripts are not part of the mandatory native smoke suite.

## Combined posed geometry export

`exportPosedGeometry(int mesh, float[] xyz, float[] normals)` computes positions and shading normals in one pass over joint transforms and weights. Both arrays must be distinct, non-null and have exactly three floats per vertex. Requires an existing skinned mesh with normals. Invalid inputs or a failed deformation leave both arrays unchanged. Individual exports remain supported and share the same implementation. The ChuGL bridge now uses the combined operation. No persistent pose cache is introduced, so pose changes and model replacement need no cache invalidation. This removes duplicate skin traversal for paired exports; actual speedup is not yet benchmarked.

## Scene hierarchy inspection

`nodes()` counts all scene nodes (including bones and empty transform nodes); `nodeParent(nodeIndex)` returns the parent index, -1 for the root, -2 on failure. `nodeMeshes(nodeIndex)` counts attached meshes and `nodeMeshAt(nodeIndex,slot)` returns the scene mesh index (both return -1 on invalid input). Indices use zero-based depth-first preorder and may change when topology changes; node 0 is the root. Multiple nodes may reference the same mesh. `exportNodeLocalMatrix(nodeIndex,float[] matrix)` and `exportNodeWorldMatrix(nodeIndex,float[] matrix)` write 16 row-major floats, using current generated or imported animated transforms. World matrices include the source root transform but exclude Model3D's separate global export controls. Matrices use column-vector multiplication, with translation at indices 3, 7 and 11. Invalid input leaves the array unchanged. This is read-only scene inspection, not a complete scene editor or automatic ChuGL scene importer.

## Imported cameras and lights

`cameras()` and `lights()` return component counts, or -1 for an unloaded
model. `exportCamera(index, values)` and `exportLight(index, values)` return
the component's node index, or -1 on invalid data, invalid output size or a
missing or ambiguous node association. Output is unchanged on failure.

- Camera output is 14 floats: local position XYZ, direction XYZ, up XYZ,
  Assimp horizontal FOV in radians, aspect ratio, near and far clip
  distances, and orthographic half-width.
- Light output is 15 floats: Assimp light type (1 directional, 2 point,
  3 spot, 4 ambient, 5 area), local position XYZ, direction XYZ, diffuse
  RGB, constant/linear/quadratic attenuation coefficients, and inner and
  outer spot angles in radians (zero for other types).

After `ModelSceneBridge.bind(model)`, call `bindViewComponents()` to
reconstruct the supported cameras and lights as children of the existing
scene nodes. It returns 1 on success and exposes `cameras` and `lights`.
The caller chooses the active camera. Clear or rebind the bridge after
changing the source or replacing its scene. If a camera is in use by a
`GScene`, switch to a replacement before clearing or rebinding.
Failed component binding leaves the previous attachments in place.

The bridge supports finite perspective and orthographic projections and
directional, point and spot lights, up to 256 cameras and 256 lights.
Perspective conversion uses the source aspect ratio when set and a 1:1
fallback for interpreting the FOV otherwise. Point and spot lights use
ChuGL's distance falloff and range defaults. Assimp attenuation
coefficients remain available to callers. Ambient and area types fail the
optional component binding.

Set `CHUGL_CHUGIN_DIR` to the installed ChuGL chugin directory when running
the `model-scene-copy` smoke group to also run the 63-check headless ChuGL
scene probe and the 41-check collection and view probe. The ordinary native group
does not require ChuGL.

## Material properties and optional ChuGL textures

`exportMaterial(materialIndex,float[] properties)` writes exactly six normalized floats: base RGB, opacity, metallic, roughness. Base color falls back to diffuse, then white; opacity uses Assimp opacity if present, otherwise color alpha; metallic defaults to 0 and roughness to 1. Nonfinite data fails without writing; finite out-of-range components are clamped. `baseColorTextures(materialIndex)` counts base-color texture slots (diffuse fallback), or -1 for invalid material. It does not resolve or extract texture paths.

`ModelMaterialBridge.ck` maps RGB, metallic and roughness to ChuGL PBRMaterial. Opacity is available to callers but is not applied to the PBR shader in this bridge. `colorTexture(Texture)` accepts a caller-loaded texture; the demo accepts an optional second argument with a trusted image path and uses existing channel-zero UVs. Embedded textures, automatic relative path resolution, additional PBR maps, UV transforms and transparent rendering are deferred. No native dependency added. ChuGL compatibility and rendering remain to be validated.

## External base-color textures

`baseColorTexturePath(materialIndex,slot)` returns the canonical local filename for a readable-path candidate (existing regular file) or an empty string. Resolution uses the directory of the successfully imported model, not the current working directory. Only relative paths beneath that canonical directory are allowed; parent traversal, absolute paths, URLs, embedded resources and symlinks escaping the directory are rejected. Only UV channel zero is supported. A failed model load preserves the previous directory; clear and procedural replacement remove it. No image decoding or network access is performed by this API. The ChuGL demo attempts the first external texture automatically unless an explicit override is supplied; the bridge exposes loadExternalTexture as an opt-in method. Use trusted assets; image decoding and graphical compatibility remain unverified.

## Embedded base-color textures

`embeddedBaseColorFormat(materialIndex,slot)` returns png, jpg, ppm or an empty string for unsupported or missing embedded data. `exportEmbeddedBaseColor(materialIndex,slot,path)` exports to a new caller-chosen file with a matching extension (jpeg is also accepted for jpg); it never overwrites an existing file. PNG/JPEG compressed bytes are copied verbatim after signature checks, not decoded or fully validated. Opaque raw Assimp texels are exported as RGB PPM; raw alpha is rejected rather than lost. Limits: 64 MiB compressed or 16 million raw texels. Only base-color/diffuse slots on UV channel zero are supported. `ModelMaterialBridge.loadEmbeddedTexture(model,meshIndex,path)` explicitly extracts slot zero then loads it in ChuGL; the caller owns the output and cleanup, including on texture load failure. No automatic temporary-file creation or graphical validation. Use trusted models.

## Advanced lighting and scalar transparency

`exportMaterialLighting(materialIndex,float[] properties)` writes eight values: emissive RGB, specular RGB, linear shininess exponent, and double-sided flag. Defaults are black emission, 0.2 specular, exponent 64, single-sided; RGB and exponent are clamped to [0,1] and [0,10000], respectively. Nonfinite input fails before any output writes. Existing exportMaterial stays unchanged. The optional ChuGL bridge retains its PBR material for opaque surfaces, selects a Phong material for scalar opacity below one via activeMaterial(), and maps emission, specular and shininess (log2 exponent) where supported. Both materials receive base-color textures and culling settings; rebinding clears old texture maps. This is a Phong approximation for transparency, not transparent PBR, glTF alpha-mask support or order-independent transparency. Actual alpha blending/depth ordering and compatibility with installed ChuGL remain unverified.

## Optional ChuGL scene bridge

`boneNodeIndex(mesh, bone)` maps a Model3D bone to its scene node index.
It returns -1 for missing, invalid or ambiguous matches.
`bridge.boneAnchor(mesh, bone)` creates a ChuGL attachment point below
that joint, inheriting the joint's pose. `bridge.vertexAnchor(instance,
vertex)` creates a point on a specific mesh attachment, using its
vertex position after the latest successful bridge refresh. For vertex
anchors, local orientation is inherited from the mesh attachment.
Use the returned GGen as a parent for your objects.

Both calls return null for unsupported or invalid targets and are
limited to 4096 anchors each. Clearing or rebinding detaches all anchors.
Removing a mesh instance detaches its vertex anchors and leaves the bone
anchors attached to their joints. Keep caller objects under an anchor if
you need to retain their hierarchy after detachment. Rebind after source
replacement or topology changes.

`ModelSceneBridge.reparentPreservingWorld(node, parent)` changes a ChuGL
object's parent and retains its world transform and descendant placement
at the time of the call. Pass null as the parent to detach into world
space. The method returns 1 on success. Null objects, scene roots, cycles
and transforms that require shear or a singular inverse return 0 without
editing the graph. This edits the ChuGL graph. ModelIO source data stays
intact. Refreshing a bridge-managed node reapplies source local transforms.

`removeInstance(index)` detaches the indexed mesh attachment and removes
it from the bridge's `instances` array. Indices after it shift by one.
The method returns 1 on success or 0 for an invalid index or an unbound
bridge. Shared resource pairs remain available to the surviving instances
and are removed from the bridge when their final attachment is removed.
This operation edits the ChuGL view. Rebinding reconstructs the original
attachments from Model3D. Treat the bridge's tracking arrays as read-only.

`exportNodeTRS(nodeIndex,float[] values)` writes ten floats: local XYZ translation, quaternion XYZW, XYZ scale, including the sampled imported pose overlay. Matrices with shear, perspective, near-zero scales or reconstruction error are rejected; exact matrix export remains available. `ModelSceneBridge.ck` reconstructs the node hierarchy using GGen and creates a separate GMesh and material bridge for each mesh attachment. The root can be attached to a ChuGL scene or positioned by the caller. Refresh updates local transforms and geometry after sampling an animation; rebind after topology/material changes, even when counts match. Limits: 4096 nodes and 4096 mesh attachments, plus the individual bridge limits. The default bind(model) gives each attachment its own geometry and material. With bind(model, 1), repeated attachments of the same static source mesh share one geometry and material pair and keep separate transforms. In this mode geometryViews and appearances list resource pairs, while instances lists every attachment. Refresh uploads each shared geometry once. Ambiguous imported skinned attachments remain unsupported. Meshes use the triangulated buffers and normal requirements of ModelGeometryBridge. External base-color textures are attempted, embedded textures remain explicit. Camera and light reconstruction is opt-in via bindViewComponents(). Morph targets, global Model3D controls and automatic framing are excluded from the bridge. Refresh is not globally transactional if a later geometry fails. Run `chuck chugl_scene.ck:path/to/model.glb` from this directory with both chugins. Upstream API signatures checked; native and graphical runtime validation pending.

## Logical ChuGL scene collections

Import `ModelSceneCollection.ck` to group existing `GGen` references.
`addObject` and `removeObject` edit direct membership.
`addCollection` and `removeCollection` edit nesting by reference.
Objects and child collections may be shared among parents. Membership
operations preserve the actual ChuGL scene graph and its transforms.
Mutators return 1 on success and 0 for a rejected edit, including duplicate
entries and direct or indirect cycles. Use the count and indexed accessor
methods for inspection and treat the underlying arrays as read-only.

`collectObjects(output)` returns the unique reachable objects by
breadth-first collection order and insertion order within each collection.
It replaces the caller's output on success and leaves it unchanged on
failure. Each direct list and traversal is bounded at 4096 distinct
entries per kind.

`instantiateMeshes()` returns a new movable root for a snapshot of the
collection's mesh members. It creates a separate GMesh for each unique
member and copies the ancestor transforms needed to preserve initial
placement, up to 4096 nodes. Meshes share the source Geometry and Material
objects. Transforms and membership are snapshots. Changes to shared
resources remain visible to all their users. Non-member ancestors supply
transforms only, and custom object behavior and unrelated descendants are
excluded. An empty collection, a non-mesh member, missing resources or
an exceeded limit returns null. The source hierarchy remains intact.
Call `detachSubgraph()` on the returned root to dismantle that instance.

`instantiateView(include, exclude)` builds a filtered mesh snapshot of
the receiver, using optional logical collections as filters. A null
include selects all source members. A non-null include selects their
intersection with the source. Exclusion removes its members from that
selection and takes precedence. Filters can contain individual objects
and nested collections. A valid empty selection returns an empty root,
while invalid data returns null. Excluded ancestors still supply
transforms to selected descendants through transform-only nodes.

Attach each root to its own ChuGL scene for independent view layers,
and select the active scene with `GG.scene(scene)`. A view captures
selection and transforms at creation. Recreate it after membership
changes. Mesh resources remain shared and the source scene stays intact.

## Explicit animation playback controller

Each Model3D owns a playback cursor. playAnimation(clip,loop) samples time zero and starts playback at speed 1. advanceAnimation(deltaSeconds) advances explicitly (0–86400 s per call); no thread or implicit wall clock. playbackSpeed(speed) accepts 0.0625–16; pauseAnimation(1 or 0) pauses/resumes; seekAnimation(seconds) wraps or clamps, disallowed during a transition. fadeAnimation(clip,durationSeconds) begins a linear crossfade to a different clip at time zero, requiring matching channel sets, with both cursors advancing at the current speed and the blend clock using unscaled elapsed seconds. Fade duration 0–3600 exclusive of zero. No nested fades. playbackTime(), playbackClip(), playbackEnded() report current source state; a nonlooping clip holds its endpoint. stopAnimation() leaves the last pose and clears playback. Model replacement and explicit sample/blend reset the controller. Rebind/restart after structural edits. A failed evaluation preserves cursor and pose. The scene demo advances from ChucK's clock once per frame. Offline synchronous computation, not a hard realtime guarantee. Native and graphics tests pending.

## Extruded silhouette geometry

createSilhouette(width,height,int[] alpha,threshold,depth) replaces the model with a centered XY extrusion of pixels whose alpha is at least threshold (1–255). Dimensions 1–256; exact array size width*height, values 0–255; depth 0.0001–1000000. Each pixel is one model unit, top image row maps to positive Y, depth spans +/-depth/2. Front and back quads are triangulated; side walls occur only on exposed edges, preserving holes and disconnected components. Flat outward normals are supplied. Faces use separate vertices for sharp normals; this is not a welded or guaranteed manifold mesh. Empty masks and invalid arguments preserve the previous model. Color/material mapping and exact vector curve triangulation are not included. Compatible with VectorImage.exportAlpha; no extra native dependencies. Native validation pending.

## Heightmap geometry

createHeightmap(width,height,float[] heights,spacing,heightScale) replaces the model with a shared-vertex triangular grid. Dimensions 2–512 per axis, exact array length width*height, finite heights in [0,1], spacing 0.0001–1000000, heightScale 0–1000000. XY coordinates are centered, top image row maps to positive Y, Z equals height*heightScale. Two triangles per grid cell with positive Z winding, area-weighted normalized vertex normals and UV channel zero (top row V=1). Invalid input preserves the previous model. This is an open surface, not a closed solid. No texture is embedded. Compatible with RasterImage.exportHeightmap; no new dependency. Native validation pending.

## Array and mirror generators

`destination.arrayMeshFrom(source, mesh, count, step)` creates a
single editable mesh containing `count` copies. The first copy is
at the source positions, and each subsequent copy adds another
`vec3 step` in mesh-local coordinates.

`destination.mirrorMeshFrom(source, mesh, axis, plane)` includes
the original mesh and one copy reflected across the specified
mesh-local plane. Use axis 0 for X, 1 for Y or 2 for Z. The reflected
faces reverse winding, and their normals and tangents reflect with
the geometry.

Both generators support static triangles and polygons and carry UVs,
colors and material into the resulting mesh. The copies have separate
vertices, including any vertices on a mirror plane. Regenerate from
the source to update the result, or pass a generated mesh to another
operation. The destination is published only after validation succeeds.

## Screw, Solidify, Skin, Wireframe and Build generators

- `screwProfile(profile, axisOrigin, axisDirection, angle, segments, rise)`
  sweeps an ordered profile around an arbitrary axis and adds the signed
  total axial rise over the sweep. The angle is in radians. With nonzero
  rise it supports up to 64 turns and leaves both angular ends open.
  Each sector must span less than half a turn. Zero rise uses the
  revolution rules.
- `solidifyFrom(source, mesh, thickness)` offsets a static surface
  inward along its area-weighted vertex normals, reverses the inner
  cap and joins the boundary edges. Thickness must be positive.
  The input needs consistent winding and at most two incident faces
  per edge. UVs, vertex colors and material are retained. Choose a
  thickness that fits the geometry to avoid shell self-intersections.
- `skinGraph(vertices, edgePairs, radii, spacing)` creates a closed,
  sampled volume around a graph. Supply two indices per edge and a
  positive radius per vertex. Edge thickness interpolates between
  vertex radii, and the sampled volumes join at branches.
- `wireframeFrom(source, mesh, radius, spacing)` creates closed
  geometric struts along the unique polygon edges, with rounded joints.
  Skin and Wireframe use the implicit surface tessellator. The grid
  spacing must be positive and at most the smallest radius. Smaller
  spacing improves detail within the one-million-sample grid budget.
- `buildMeshFrom(source, mesh, faceCount)` reveals a prefix of a
  static mesh's stored faces and copies their referenced vertices,
  attributes and material. Zero faces clears the destination.
  Drive the count from ChucK to animate the reveal.

A destination may also serve as the source for a snapshot operation.
An invalid argument or exceeded budget preserves the destination.

## Procedural sculpting

`destination.sculptFrom(source, mesh, operation, center, radius, strength,
direction, falloff)` applies a local brush to a static mesh snapshot.
The center and positive radius are in mesh-local units. Falloff 0 is
linear, 1 is smoothstep, and 2 is squared. Vertices at or beyond the
radius retain their positions.

| Operation | Brush | Parameters |
| --- | --- | --- |
| 0 | Draw / subtract | Signed distance along the normalized direction. |
| 1 | Smooth | Blend from 0 to 1 toward the mean of the original edge neighbors. |
| 2 | Flatten | Blend from 0 to 1 toward the plane through the center with the given normal direction. |
| 3 | Crease | Positive depth opposite the normalized direction, with a sharper falloff and an inward pinch. |
| 4 | Inflate / deflate | Signed distance along each original area-weighted vertex normal. |
| 5 | Grab | Signed multiplier for the supplied displacement vector. |

Use successive calls to program a stroke. A call can read from and write
to the same object, and each brush samples the geometry at the start
of its call. The snapshot retains topology, UVs, colors and material.
Normals and tangents can be recalculated afterward. Failed calls
preserve the destination.

`refineSculptFrom(source, mesh, center, radius, edgeLength, passes)`
triangulates a snapshot and splits edges longer than `edgeLength`
that intersect the brush sphere. The split is shared by adjacent
triangles and interpolates UVs and colors. Use one to eight passes,
then apply a brush to the refined mesh. The edge length controls
which edges split on each pass.

`sculptSymmetricFrom` takes the same arguments as `sculptFrom`,
followed by `axes` and `pivot`. Add bits 1 for X, 2 for Y and 4 for Z.
The stroke center and direction reflect across the selected planes
through the pivot. Where brushes overlap, the strongest one governs
and equal influences are averaged.

For a whole-mesh change in resolution, use `multiresFrom` before
sculpting or `remeshFrom` to reconstruct a closed sculpted mesh
on a voxel grid. The remesh uses the same limits described under
Topology modifiers.

## Sculpt masks, texture painting, and weights

`ModelSculptMask.ck` works with a protection array in vertex order.
Zero applies the full stroke, one protects the vertex, and intermediate
values attenuate it. `fromFaces` protects the vertices incident to a
caller-supplied group of face indices. `invert` complements protection,
`feather` blends it toward the original neighbors along mesh edges,
and `sculpt` applies a masked `sculptFrom` stroke atomically.

`ModelTexturePaint.ck` projects a caller-supplied triangle hit to
texture pixels from the three barycentric weights and channel-zero UVs.
`pixel` uses normalized UVs and flips V into image rows.
`paint`, `clone`, and `sample` act on the nearest pixel through
RasterIO. Paint and samples use normalized RGBA. Use the returned
pixel coordinates with RasterIO brush strokes for multi-pixel tips.
The edited texture remains a RasterImage until assigned to a material.
Existing `setColors` and `exportColors` cover vertex colors directly.

`ModelWeightPaint.ck` edits an existing generated skeleton.
`paint` blends a chosen bone toward full influence per vertex,
`blend` interpolates a dense target by per-vertex coverage, and
`feather` smooths each bone channel over mesh edges. `transfer`
takes one explicit source vertex index for each destination vertex.
Source and destination skeletons use the same bone index order.
The four largest influences are retained and normalized, with ties
resolved by bone index. The existing pose and hierarchy are retained.

## Texture fields, UV layout, and maps

`ModelIO.sampleTextureField(kind, position, seed, parameter)` evaluates
a scalar in [0,1] in 3D coordinates. Apply scale or other transformations
to the coordinates in ChucK. Field kinds 0–8 are gradient Noise, Voronoi
distance, Wave, Brick, Checker, Gradient, White Noise, Magic and Gabor.
The Wave and Magic parameter is phase in radians; Brick takes a mortar
width from 0 to 0.5, and Gabor takes a frequency from above zero to 64.
The remaining fields use the seed where applicable.

`ModelUVLayout.ck` projects UVs with planar (0), cylindrical (1),
spherical (2), or dominant-axis cube atlas (3) coordinates. An empty
frame array uses mesh-local coordinates; a row-major 3×4 matrix selects
a caller-defined frame. Use the first 12 entries of
`exportNodeWorldMatrix` to project a scene instance. `transformUV`
applies a subsequent affine UV transform.

Use a ChucK array of edge endpoint pairs to mark, inspect, or clear
seams. `uvSeamsFrom` cuts the indexed fans along those edges in an
independent snapshot. `ModelUVLayout.unwrap` stages the seam cut,
an optional angular cut, projection, and packing. Supply explicit
edges for guided layout, an angle with an empty edge list for automatic
layout, or both for a hybrid layout. An angle of -1 skips the angular
cut. `pack` maps disconnected indexed islands to padded atlas cells.
Projection and packing are geometric approximations; choose seams and
frames that suit the mesh.

`ModelTextureMaps.ck` derives a tangent-space normal map from a raster
height channel with `bump`, binds normal and ambient occlusion maps to
ChuGL's existing PBR material with `bind`, and samples a raster channel
at mesh UVs to deform a snapshot with `displace`. Displacement uses
nearest-pixel sampling, a caller direction and signed strength.

## ChuGL lighting and camera workflows

Use the native point, directional and spot lights and `GScene.ambient`
for scene lighting. `ModelSceneOptics.areaGrid` approximates a rectangular
emitter with point lights. It returns a root that you can position in
the scene, with total intensity divided over the grid.

`ModelSceneOptics.perspective` computes vertical FOV from sensor height
and focal length in matching units. `orthographic` sets the view height.
Both configure near and far clip planes.

`panorama` composes six square 90° raster views taken at the same
position. Supply views in order +X, -X, +Y, -Y, +Z, -Z. Use +Y up on
horizontal views, -Z up for the +Y view, and +Z up for the -Y view.
The equirectangular result uses nearest-pixel sampling and faces +Z
at the center. Render the source views with ChuGL.

`depthOfField` applies a depth-driven raster aperture blur to a
captured image. Supply one scene depth per pixel and a focus depth.
The absolute distance from focus divided by spread controls the blur
radius. This is a post-process approximation with a caller-supplied
depth field.

## Editable PBR values and object ID views

`setPbrMaterial(material, color, metallic, roughness, emission)` edits
the four normalized properties of a generated material. It preserves
opacity, textures and other properties. `ModelMaterialBridge.bind`
reads these values into the existing ChuGL material.

`ModelObjectIdView.build(meshes, ids)` builds a separate ChuGL root
that shares geometry and uses flat materials. It captures each selected
mesh's ancestor transforms and accepts IDs from 1 to 16777215, with
zero reserved for background. Reuse an ID for parts of the same object.
Attach the root to a separate scene for a color pass. On readback,
`ModelObjectIdView.decode` expects linear RGB from an unmixed pixel.

`ModelSurfacePass.build(meshes)` provides a ChuGL view whose RGB
channels contain signed world-space normals and whose alpha channel
contains linear view depth. `ModelMotionPass.build(mesh, previousMvp)`
uses the previous row-major local-to-clip matrix to write signed
current-minus-previous UV displacement in RG. Both views use a
nonblended RGBA32Float target. Motion follows rigid meshes and camera
changes represented by the supplied matrix. For skinning or morphing,
`ModelMotionPass.buildDeformed(mesh, previousMvp, previousPositions)`
also takes the prior frame's packed local XYZ positions. Capture those
positions before updating the mesh. Vertex order and topology must stay
consistent across the two frames.

`ModelAovPass.build(meshes, overrides)` applies one output material per
mesh while preserving geometry and placement. `configure` connects the
scene and its camera to a dedicated target with MSAA disabled.
`ModelLightPass.build(mesh, component, source, tint)` offers independent
ambient, direct diffuse, emissive and direct specular views in camera
space. The diffuse and specular views use the scene lights. The
emissive view uses the supplied texture and tint.

With OpenEXR 3 available at build time, `ModelCryptomatte.build`
creates an object matte view and assigns stable hashes to object names.
Render it to a black RGBA8 target with MSAA disabled at an integer
multiple of the output size. After `Texture.read()` completes,
`ModelCryptomatte.save(texture, path, layer, grid, hashes)` ranks sample
coverage and writes six ID/coverage pairs per pixel in named FLOAT
channels. The exporter writes the Cryptomatte hash and conversion
metadata and preserves existing destination files.

`ModelTransmissionView.build(mesh, background, ior, transmission,
thickness, tint)` renders a screen-space refractive slab using the
linear color texture of an earlier opaque pass. It applies Snell
refraction and angle-dependent Fresnel attenuation. Use separate input
and output textures. The sampled background supplies visible
screen-space color for the single slab.

`ModelTransmissionView.buildVolume` models a dielectric with locally
parallel entry and exit interfaces. The red channel of the thickness map
scales the supplied world-unit thickness. RGB absorption coefficients
are measured per world unit and attenuate light along the refracted
path. Samples outside the background texture use the scene cubemap.
The cubemap represents distant surroundings. Scene geometry outside
the camera view and multiple overlapping dielectric volumes are outside
this model.

`ModelSceneLibrary.create(model, metersPerUnit)` makes a separate scene
from a model snapshot, with independent geometry and materials. The
scale applies to model placement and imported camera clipping distances.
`duplicate(scene)` copies the stored model, background color and ambient
light. `remove(scene)` detaches the model and drops the library entry.

`ModelUVBake.view(mesh, mode, sourceTexture, tint)` builds a view for a
ChuGL scene pass. Modes 0–2 rasterize a mesh with nonoverlapping UVs into
an atlas. Mode 0 writes ambient and direct diffuse lighting, mode 1
writes world-space normals mapped to RGB, and mode 2 samples the
supplied source texture and multiplies it by the tint. Mode 3 renders
the camera view using quantized diffuse illumination. A render target
with WebGPU-aligned rows supports readback via `Texture.read()`.
`ModelProjectedBake.build` traces up to 1,024 source triangles in
destination-local space. Mode 0 projects the nearest geometric normal
onto the destination UV tangent basis. Mode 1 traces eight hemisphere
samples and writes visibility in alpha and a single-bounce estimate
from caller-supplied surface radiance in RGB. Use a linear render target
and a nonoverlapping destination UV layout.
`chugl_model_uv_bake_test.ck` exercises all modes on the GPU with
ChucK audio enabled.
Use a black clear color and a linear output without post-processing.
Mixed edge pixels require separate handling.

## Geometric distribution

- `ModelIO.sampleBoxPlacements(minimum, maximum, seed, minimumDistance, positions)`
  samples uniform positions in an axis-aligned region. Equal endpoints
  on an axis permit planar and linear regions.
- `source.sampleSurfacePlacements(mesh, seed, minimumDistance, positions, normals)`
  samples triangles in proportion to their area and writes flat unit
  normals for orientation. Outputs are distinct arrays of equal length.
  Both samplers use the output length as the requested quantity
  (1–16384). A zero minimum distance selects independent random
  samples. A positive distance selects Poisson-disk rejection sampling
  in 3D. If the sampler cannot fill the array within its attempt budget,
  it returns 0 and preserves the output. Derive the quantity from a
  density in ChucK and pass region or placement values from other sources.
- `source.vertexPlacements(mesh, positions)` exports mesh-local vertices
  in stored order into an exactly sized `vec3[]` for use as placements.
  Curve samplers can also supply the placement array.
- `destination.placeMeshFrom(source, mesh, positions)` materializes
  translated copies of a static mesh into one editable mesh. It shares
  the retained topology and attribute rules of `arrayMeshFrom`.
- `ModelSceneCollection.instantiateAt(mesh, positions, scales, rotations)`
  returns an independent ChuGL root with up to 4096 children that share
  the source geometry and material. Supply per-child scale and ChuGL
  Euler rotation vectors, or empty arrays for defaults. Positions are
  local to the returned root.

## Procedural mesh fields

Import `ModelProceduralField.ck` and subclass `ModelProceduralField`.
Override `value(vec3 position)` with a scalar ChucK function and, if
needed, `includes(vec3 position)` with a predicate. Both receive
mesh-local vertex coordinates. `sample(source, mesh, output)` writes
one scalar per vertex into an exactly sized float array. Inactive
vertices sample to zero.

```chuck
@import "ModelIO";
@import "./ModelProceduralField.ck";

class Ripple extends ModelProceduralField {
    fun float value(vec3 point) { return 0.5 + 0.5 * Math.sin(point.x); }
    fun int includes(vec3 point) { return point.y >= 0.0; }
}

Model3D source, result;
Ripple ripple;
if(source.createBox(2.0,2.0,2.0)) {
    ripple.apply(source,0,result,@(0.0,0.0,0.25),
                 @(0.0,0.0,0.0,1.0),@(0.1,0.5,1.0,1.0));
}
```

`apply` groups two operations on a static mesh snapshot. It multiplies
the field by the direction for displacement and clamps the field to
[0,1] for interpolation between the two RGBA colors. Inactive vertices
retain their positions and receive the low color. The destination
changes only after both operations succeed. Use the sampled array
directly to compose a different procedure or drive attributes with
other ChucK functions.

## Mesh attribute editing

- `computeWeightedNormals(mesh, weighting)` weights the triangle
  contributions by area (0), corner angle (1), or their product (2).
  The area mode matches `computeNormals`.
- `transferAttributes(mesh, source, sourceMesh, channels, maximumDistance)`
  samples the closest point on the source triangles in a shared local
  coordinate frame. Add flags 1 for UVs, 2 for RGBA colors and 4 for
  normals. The call uses barycentric interpolation, normalizes the
  resulting normals, and leaves vertex positions and topology intact.
  All destination vertices must fall within the specified distance.
- `setSkinWeights(mesh, weights)` replaces weights on an existing
  generated skeleton without resetting its poses or hierarchy. Like
  `setSkin`, it takes a dense, vertex-major buffer of 0–1 weights and
  normalizes up to four positive influences per vertex. Bones may
  become unused and retain their indices.
- `transformUV(mesh, matrix)` transforms channel-zero UVs. Supply
  six row-major coefficients for a 2×3 affine matrix. Coordinates
  remain in the caller's UV space, with no wrapping or clipping.

These editing methods target generated meshes. The attribute transfer
source can be an imported mesh. All selected edits are applied together
after validation, and edits to UVs or normals invalidate tangents.

## Topology modifiers

Each modifier takes a static source mesh and publishes an independent
destination snapshot. Failed calls preserve the previous destination.

- `remeshFrom(source, mesh, spacing)` samples a signed distance field
  around a closed, consistently oriented indexed surface and extracts
  a new triangle mesh. Smaller positive spacing captures more detail
  within the sampling budget. It keeps the material and replaces the
  vertex data with geometry reconstructed from the grid.
- `decimateFrom(source, mesh, cellSize)` clusters nearby vertices into
  cubic cells anchored at the mesh's minimum coordinates. It keeps
  the first vertex and its UV and color in each cell, and removes
  collapsed faces. Cell size controls the approximation and may
  affect seams. Use a positive size that retains at least one face.
- `weldFrom(source, mesh)` applies the same exact attribute-aware weld
  as `weldDuplicateVertices` and returns the number of removed vertices.
  A return value of 0 still publishes a valid snapshot. Failure returns -1.
- `edgeSplitFrom(source, mesh, angle)` separates vertex fans across edges
  with a dihedral angle above the threshold (0 to π radians). It retains
  UVs, colors and material. Recompute normals after splitting. Edges
  with more than two incident faces are rejected.
- `multiresFrom(source, mesh, level)` creates a level-of-detail snapshot.
  Level 0 copies the base. Levels 1–8 repeatedly divide each triangle
  into four with shared midpoints and interpolated UVs and colors.
  Choose levels against the same base to switch resolution.

## Static mesh deformers

Deformers take a source `Model3D` and a mesh index as their first
arguments. They create a single editable snapshot in the destination
and retain polygon topology, UVs, colors and material. Normals and
tangents can be regenerated after deformation. Pass a snapshot to
the next operation to compose deformations, or regenerate it from
the original to animate parameters. Failed calls preserve the destination.

- `deformAxialFrom(source, mesh, mode, axis, pivot, amount)` supports
  Bend (mode 0, signed radians per unit toward the next cyclic axis),
  Twist (mode 1, signed radians per unit), Taper (mode 2, scale
  `1 + amount * axialDistance` across the axis) and Stretch
  (mode 3, positive axial scale). Axis values 0–2 select X/Y/Z.
  Bend rejects points beyond its center of curvature. Taper rejects
  nonpositive cross-sectional scales.
- `latticeFrom(source, mesh, width, height, depth, origin, spacing, offsets)`
  interpolates a grid of `vec3` offsets trilinearly. X is the fastest
  varying dimension. The box includes both ends and leaves exterior
  vertices untouched. Each axis has 2–128 points, with at most one
  million points total and positive spacing in all axes.
- `displaceFrom(source, mesh, offsets, strength)` applies one `vec3`
  offset per vertex, multiplied by signed strength. ChucK can fill the
  array from procedural functions or sampled data such as a raster map.
- `castFrom(source, mesh, shape, axis, center, radius, strength)` blends
  toward a sphere (0), cylinder (1, preserving the axial coordinate),
  or cube (2, radius is half the side length). Strength ranges from 0
  to 1. Vertices at the projection center or cylinder axis stay in place.
- `warpFrom(source, mesh, center, target, radius, strength)` adds the
  center-to-target displacement with linear radial falloff.
- `waveFrom(source, mesh, travelAxis, heightAxis, amplitude, wavelength, phase)`
  adds a sine wave along the height axis. The travel and height axes
  must differ. Wavelength is positive and phase is in radians.

## Text outlines and sampled extrusion

Use VectorIO to shape text with the installed fonts. `textToPath(index)`
detaches the editable text from its font settings while retaining the
curves. Read the resulting path commands with `getPath(index)`.

```chuck
@import "VectorIO";
@import "ModelIO";

VectorImage glyph;
Model3D mesh;
int mask[64*64];
if(glyph.create(64,64) &&
   glyph.addText("O","Sans",40.0,400,0,4.0,2.0,0xffffff,1.0) &&
   glyph.textToPath(0) &&
   glyph.exportAlpha(64,64,mask)) {
    mesh.createSilhouette(64,64,mask,128,6.0);
}
```

The canvas and text coordinates determine clipping. The mask resolution
and alpha threshold determine the sampled boundary, including the counters
inside letters. The extrusion is six units deep in this example and uses
one model unit per pixel. Its front, back and exposed walls follow the
sampled mask. Use the vector path when you need the original curves.

For a planar mesh directly from paths, use
`VectorImage.sampleClosedSubpath(shape, subpath, samplesPerCurve, xy)`.
An empty output array returns the required point count. Pass a float
array of twice that size to receive XY pairs. Y is flipped into model
coordinates and the closing point is implicit. Skip empty subpaths
when iterating with `pathSubpaths` and `pathSegments`.

Concatenate the sampled XY pairs and pass them to
`Model3D.createContourMesh(xy, contourSizes)`, with one point count per
contour. It creates a triangle mesh at Z=0 with +Z winding, using
even-odd filling for nested holes and separate islands. Contours must
be simple, non-touching, and contain at least three points, with at most
4096 points total. Intersecting contours and invalid buffers leave the
previous model intact. Curves are sampled directly at 2–128 intervals
per segment, independent of pixel resolution.

`Model3D.extrudeContours(xy, contourSizes, depth)` uses the same
contours to build a closed mesh with caps at Z=0 and Z=depth. The
depth must be positive. Side walls follow the boundaries of the
tessellation, including the edges of holes and separate islands.
The caps and walls share vertices. Invalid input preserves the model.

`Model3D.bevelContours(xy, contourSizes, depth, radius, segments, profile)`
insets both caps and joins them to the original contours with bevel strips.
Use a positive radius smaller than half the depth, 1–64 segments per cap
and a profile from 0 (straight chamfer) to 1 (quadratic rounding). The
radius must also fit between nearby contour edges. Offsets that collapse
or intersect are rejected. The original contours form the middle walls,
and the inset opens holes wider at the caps. Invalid input preserves the model.

## Offline orthographic raster rendering

renderOrthographic(mesh,width,height,verticalSpan,rgb,int[] pixels) renders a selected triangle mesh in rest mesh-local coordinates, with the Model3D global translation/rotation/scale controls applied. The camera looks from positive Z toward the origin, positive Y is up, verticalSpan sets the visible height in model units and aspect ratio determines the horizontal span. Larger Z wins the depth test; ties keep the first triangle. Flat face shading uses a +Z directional light with 25% ambient intensity, caller-supplied RGB, no culling, and transparent background. Outputs straight RGBA8, exact preallocated width*height*4, dimensions 1–2048, verticalSpan 0.0001–1e9. Limits: 1 million vertices/faces, 100 million bounding-box pixel visits. Invalid input or exceeded limits leave output unchanged. Degenerate projected triangles are skipped. No scene hierarchy, posed vertices, materials, texture sampling, perspective, antialiasing or GPU dependency. Compatible with RasterImage.importPixels. Native validation pending.

## Orthographic vector projection

projectTriangles(mesh,width,height,verticalSpan,rgb,float[] triangles) projects rest mesh-local triangles with global controls, same camera and flat lighting as renderOrthographic. Exact output length faces(mesh)*7: x0,y0,x1,y1,x2,y2,packed RGB (integer represented exactly as float), sorted by increasing average Z; equal depths retain source face order. Dimensions 1–4096, 1–4096 triangular faces, up to 1 million vertices, projected coordinates within +/-1000000. Degenerate triangles are retained in the array, skipped by VectorImage.importTriangles. Failure preserves output. This painter's algorithm is approximate for intersecting or depth-overlapping triangles, not a per-pixel Z-buffer. No hierarchy, skinning, textures or materials. Native validation pending.

## Geometry-to-audio sonification

exportAudioSamples(mesh,axis,float[] samples) reads rest mesh-local vertices in stored order, axis 0=X, 1=Y, 2=Z. The selected coordinate range is mapped linearly to [-1,1], constant axes produce silence. The output array length determines the number of mono samples (1–33554432); linear interpolation samples the normalized vertex sequence uniformly from first to last vertex, or first only for length one. Up to one million vertices. No topology traversal, pose or global transforms, antialiasing or automatic pitch control; vertex ordering affects the waveform. Invalid input leaves output unchanged. Feed to AudioBuffer.importSamples with a caller-selected sample rate, optionally high-pass, fade and attenuate before playback. This is sonification rather than physical acoustic simulation. No new dependency. Native validation pending.

## Geometry-to-MIDI sonification

exportPitches(mesh,axis,lowPitch,highPitch,int[] pitches) maps the selected rest mesh-local coordinate (0=X, 1=Y, 2=Z) to the inclusive MIDI range 0–127, normalized over the mesh's coordinate range. Constant coordinates map to the rounded midpoint pitch. The caller-sized array (1–100000 entries) uniformly samples stored vertex order by linear interpolation, including both endpoints (one entry uses the first vertex). Up to one million vertices. No rests are generated; use MidiSequence.importPitches for tempo, duration and velocity. Adjacent equal pitches merge in that importer. No topology traversal, posed geometry or global transformations. Invalid inputs preserve output. This is creative sonification, not acoustic simulation. No new dependency. Native validation pending.

## Orthographic animation to video

renderOrthographic(mesh,width,height,verticalSpan,rgb,backgroundRGB,int[] pixels) uses the existing orthographic renderer with opaque RGB background and alpha 255 everywhere, compatible with VideoWriter.appendFrame. Same geometry, controls, depth buffer, flat lighting, dimensions and resource limits as the transparent overload. The background must be 0–0xffffff. Invalid input preserves output. Example turntable_video.ck renders a rotating procedural box to lossless MKV at 25 fps. The renderer uses one rest mesh, not posed skeletal animation, textures or scene-node transforms. No new dependencies. Native validation pending.

## Batch box geometry

createBoxes(float[] boxes) takes 1–4096 axis-aligned boxes, six values each (xmin,ymin,zmin,xmax,ymax,zmax), finite coordinates within +/-1e9 and strictly positive dimensions even after conversion to Assimp coordinate precision. Produces one mesh with independent closed boxes, 24 face-local vertices, 12 outward-wound triangles per box, flat face normals and per-face UVs. Success replaces scene and resets controls; failure preserves scene. Intersections are not Boolean-unioned. Compatible with MidiSequence.exportNoteBoxes. No new dependencies; native validation pending.
