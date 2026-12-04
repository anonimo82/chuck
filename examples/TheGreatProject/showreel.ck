// The Great Project | 389-family procedural showreel
//
// Run in Windows PowerShell from the ChucK repository root.
// Requires ChucK 1.5.5.9, the existing multimedia chugin build, the ChuGL
// readback build for BLD-41/42, and the FFmpeg already installed by MSYS2.
// For example, expose the existing tools and DLLs to all child processes:
// $env:PATH = "$PWD/build/multimedia-windows/install/chugins/_deps;$PWD/build/chugl-bld-backend;C:/msys64/ucrt64/bin;$env:PATH"
// $env:MAGICK_HOME = "C:/msys64/ucrt64"
// $env:MAGICK_CODER_MODULE_PATH = (Get-ChildItem "$env:MAGICK_HOME/lib/ImageMagick-*/modules-*/coders" -Directory | Select-Object -First 1).FullName
//
// Coverage only, with no files written:
// chuck --silent examples/TheGreatProject/showreel.ck:plan
//
// Render a 1280x720 H.264/AAC MP4 for GIM, GLX, BLD, KDN, SCR or AUDIO:
// chuck --silent --caution-to-the-wind examples/TheGreatProject/showreel.ck:GIM
//
// --caution-to-the-wind enables Std.system() for the local ChucK and FFmpeg
// subprocesses. Run only from a trusted checkout. All shell arguments are
// constructed from constants and the checked-in table below.
// To resume a stopped run, append :RUN_ID after the group name.
// Each run writes build/tgp-series-GROUP-RUN_ID/GROUP.mp4. It contains
// 60 frames at 24 fps per family (2.5 seconds) and one synthesized music track.
// Source clips and audio examples are never mapped to the finished audio track.
// Instrumented examples capture intermediate states: image edits, sampled
// vector and video timelines, skinning, pages, waveforms and MIDI notes.
// File-based examples are executed unchanged. When intermediate media is
// unavailable the scene shows a labeled workflow illustration.

// ID followed by up to three recipes (script, arguments, title, API).
// $ denotes the generated fixture directory and % the scene output prefix.
[
    "GLX-01|GLX-01/setVectorFrameRate.ck||Set frames per second|VectorIO|GLX-01/createVectorDocument.ck||Create an editable vector document|VectorIO|GLX-01/setVectorDuration.ck||Set the animation duration|VectorIO",
    "GLX-02|GLX-02/drawVectorRectangle.ck||Draw a rectangle|VectorIO|GLX-02/drawVectorCircle.ck||Draw a circle|VectorIO|GLX-02/drawVectorEllipse.ck||Draw an ellipse|VectorIO",
    "GLX-03|GLX-03/drawClosedVectorPath.ck||Draw a closed path|VectorIO|GLX-03/moveVectorPathNode.ck||Move a Bézier node|VectorIO|GLX-03/setVectorPathTangent.ck||Set a node tangent|VectorIO",
    "GLX-04|GLX-04/removeVectorPathNode.ck||Remove an intermediate path node|VectorIO|GLX-04/reverseVectorPathDirection.ck||Reverse the direction of an open path|VectorIO|GLX-04/splitVectorBezierSegment.ck||Split a cubic segment into two cubics|VectorIO",
    "GLX-05|GLX-05/createVectorGroup.ck||Create a group from two objects|VectorIO|GLX-05/deleteVectorGroup.ck||Delete a group and its children|VectorIO|GLX-05/renameVectorGroup.ck||Name a group in the hierarchy|VectorIO",
    "GLX-06|GLX-06/createVectorLayer.ck||Create an editable layer|VectorIO|GLX-06/nestVectorLayers.ck||Create a child layer|VectorIO|GLX-06/convertVectorGroupToLayer.ck||Promote a group to a layer|VectorIO",
    "GLX-07|GLX-07/translateVectorShape.ck||Translate a shape in canvas units|VectorIO|GLX-07/scaleVectorAxes.ck||Scale the axes independently|VectorIO|GLX-07/reflectVectorShape.ck||Reflect a shape across a vertical line|VectorIO",
    "GLX-08|GLX-08/setVectorFillOpacity.ck||Set fill alpha|VectorIO|GLX-08/setVectorSolidFill.ck||Apply a uniform RGB fill|VectorIO|GLX-08/fillVectorWithNonzeroRule.ck||Fill paths using the nonzero winding rule|VectorIO",
    "GLX-09|GLX-09/setVectorMiterLimit.ck||Cap the length of sharp miter joins|VectorIO|GLX-09/setVectorStrokeCaps.ck||Select butt, round, or square caps|VectorIO|GLX-09/setVectorStrokeOpacity.ck||Change the stroke alpha|VectorIO",
    "GLX-10|GLX-10/moveVectorGradientStop.ck||Change the offset of a color stop|VectorIO|GLX-10/moveVectorRadialGradientFocus.ck||Move the focus independently of the radial center|VectorIO|GLX-10/recolorVectorGradientStop.ck||Change a stop color|VectorIO",
    "GLX-11|GLX-11/clipVectorWithPathMask.ck||Clip vector artwork to a path|VectorIO|GLX-11/maskVectorWithAlpha.ck||Apply the mask path opacity to the artwork|VectorIO|GLX-11/invertVectorPathMask.ck||Keep the area outside a mask path|VectorIO",
    "GLX-12|GLX-12/zigzagVectorPath.ck||Add zigzags to a line|VectorIO|GLX-12/setVectorTrimStart.ck||Trim the first quarter of an open path|VectorIO|GLX-12/offsetVectorTrimWindow.ck||Shift a trim window along an open path|VectorIO",
    "GLX-13|GLX-13/setVectorRepeaterCount.ck||Render the original plus two additional copies|VectorIO|GLX-13/scaleVectorCopies.ck||Scale successive copies around a shared anchor|VectorIO|GLX-13/translateVectorCopies.ck||Repeat an object with a progressive translation|VectorIO",
    "GLX-14|GLX-14/insertVectorKeyframe.ck||Insert an intermediate scalar key|KeyframeIO|GLX-14/deleteVectorKeyframe.ck||Delete a key from the curve|KeyframeIO|GLX-14/editVectorKeyframeValue.ck||Change the value at a fixed key time|KeyframeIO",
    "GLX-15|GLX-15/holdVectorKeyframeValue.ck||Hold a value until the next key|KeyframeIO|GLX-15/easeInVectorKeyframes.ck||Accelerate from the initial key|KeyframeIO|GLX-15/sampleVectorLinearInterpolation.ck||Sample a constant rate of change|KeyframeIO",
    "GLX-16|GLX-16/interpolateVectorPathNodes.ck||Interpolate the positions of corresponding nodes|VectorIO|GLX-16/interpolateVectorPathTangents.ck||Interpolate cubic control points|VectorIO|GLX-16/morphCompatibleVectorPaths.ck||Interpolate between compatible closed paths|VectorIO",
    "GLX-17|GLX-17/sampleVectorPositionOnTrajectory.ck||Sample an object position along a trajectory|VectorIO",
    "GLX-18|GLX-18/createVectorComposition.ck||Snapshot a vector shape as a reusable composition|VectorIO|GLX-18/duplicateVectorCompositionInstance.ck||Duplicate an instance while preserving the shared resource|VectorIO|GLX-18/instantiateVectorComposition.ck||Make two instances share a composition resource|VectorIO",
    "GLX-19|GLX-19/setVectorLayerStartTime.ck||Set the first visible instant of a layer|VectorIO|GLX-19/setVectorLayerEndTime.ck||Set the exclusive end of the visible span of a layer|VectorIO|GLX-19/offsetVectorInstanceTime.ck||Delay the start of a composition instance|VectorIO",
    "GLX-20|GLX-20/createVectorTextObject.ck||Add a text object with editable content|VectorIO|GLX-20/editVectorTextContent.ck||Replace the wording of a text object|VectorIO|GLX-20/chooseVectorTextFont.ck||Choose a font family for vector text|VectorIO",
    "GLX-21|GLX-21/embedPixelsInVectorDocument.ck||Embed RGBA pixels directly into a vector document|VectorIO",
    "GLX-22|GLX-22/countVectorTraceColors.ck||Count detected visible colors within the palette capacity|VectorIO|GLX-22/sortVectorTraceColors.ck||Order detected palette colors by packed RGB|VectorIO|GLX-22/detectVectorTracePalette.ck||Derive a palette from visible pixel frequencies|VectorIO",
    "GLX-23|GLX-23/collectVectorDocumentPalette.ck||Collect the unique colors from document paint|VectorIO|GLX-23/registerVectorSharedColor.ck||Register a shared color resource|VectorIO|GLX-23/replaceVectorSharedFont.ck||Change the font for text objects using the same family|VectorIO",
    "GLX-24|GLX-24/alignVectorObjectsToCanvas.ck||Align right edges against the canvas|VectorIO|GLX-24/alignVectorObjectsToSelectionBounds.ck||Align objects to the selection bounding box|VectorIO|GLX-24/distributeVectorObjectsVertically.ck||Space objects vertically across the canvas|VectorIO",
    "GLX-25|GLX-25/renderVectorAtOutputResolution.ck||Choose render dimensions different from the canvas|VectorIO|GLX-25/renderSelectedVectorObjects.ck||Render only a selected subset|VectorIO",
    "GLX-26|GLX-26/exportVectorMovie.ck|%result.mkv|Export Vector Movie|VideoTimelineExport",
    "GLX-27|GLX-27/checkVectorExportCompatibility.ck||Check Vector Export Compatibility|VectorIO",
    "GLX-29|GLX-29/generateVectorShapesProgrammatically.ck||Create and position shapes from computed values|VectorIO|GLX-29/processVectorDocumentsInBatch.ck||Apply a resizing operation to several independent documents|VectorIO|GLX-29/useVectorPixelsInRasterPipeline.ck||Extend vector output by passing pixels to raster processing|VectorIO / RasterIO",
    "GIM-01|GIM-01/resizeRasterCanvas.ck||Expand a canvas while moving its pixels|RasterIO|GIM-01/clearRasterCanvas.ck||Release the current image buffer|RasterIO|GIM-01/readRasterCanvasDimensions.ck||Query the dimensions in pixels|RasterIO",
    "GIM-02|GIM-02/flattenRasterLayerStack.ck||Flatten visible layers into one raster layer|RasterIO|GIM-02/renameRasterLayer.ck||Set and retrieve a layer name|RasterIO|GIM-02/lockRasterLayer.ck||Protect a raster layer against edits|RasterIO",
    "GIM-03|GIM-03/blendRasterColor.ck||Composite two colors using color|RasterIO|GIM-03/blendRasterDarken.ck||Composite two colors using darken|RasterIO|GIM-03/blendRasterLighten.ck||Composite two colors using lighten|RasterIO",
    "GIM-04|GIM-04/readRasterChannelAtPixel.ck||Read a channel from one pixel|RasterIO|GIM-04/extractRasterChannel.ck||Extract a channel as an independent array|RasterIO|GIM-04/initializeRasterAlphaChannel.ck||Initialize raw alpha to fully opaque|RasterIO",
    "GIM-05|GIM-05/createRasterLayerMask.ck||Create a uniform layer mask|RasterIO|GIM-05/copyRasterAlphaToMask.ck||Initialize mask coverage from layer alpha|RasterIO|GIM-05/invertRasterLayerMask.ck||Invert mask coverage|RasterIO",
    "GIM-06|GIM-06/selectWholeRasterCanvas.ck||Set every pixel to selected|RasterIO|GIM-06/selectRasterEllipse.ck||Create an elliptical selection|RasterIO|GIM-06/restoreRasterSelectionSnapshot.ck||Restore saved selection coverage|RasterIO",
    "GIM-07|GIM-07/createRasterWorkPath.ck||Create an editable path for raster work|VectorIO|GIM-07/createRasterBezierPath.ck||Create a path with a cubic Bézier segment|VectorIO|GIM-07/deleteRasterWorkPath.ck||Remove a work path from the document|VectorIO",
    "GIM-08|GIM-08/warpRasterPerspective.ck||Warp pixels with a projective denominator|RasterIO|GIM-08/interpolateRasterWarpSamples.ck||Blend adjacent samples during a raster warp|RasterIO|GIM-08/chooseRasterWarpBorders.ck||Compare transparent and clamped warp borders|RasterIO",
    "GIM-09|GIM-09/contractRasterDeformationLocally.ck||Create inward radial displacement|MediaGeometry|GIM-09/expandRasterDeformationLocally.ck||Create outward radial displacement|MediaGeometry|GIM-09/editRasterDeformationControlPoint.ck||Write and read a specific grid control point|MediaGeometry",
    "GIM-10|GIM-10/drawRasterFilledCircle.ck||Draw a filled circle|RasterIO|GIM-10/drawRasterFilledRectangle.ck||Fill a rectangular region of pixels|RasterIO|GIM-10/drawRasterLine.ck||Draw a line between two raster coordinates|RasterIO",
    "GIM-11|GIM-11/spaceRasterBrushStamps.ck||Use stamp spacing to leave gaps along a stroke|RasterIO|GIM-11/simulateRasterBrushPressure.ck||Map simulated pressure to dab force|RasterIO|GIM-11/scatterRasterBrushStamps.ck||Scatter stamps about a nominal brush position|RasterIO",
    "GIM-12|GIM-12/fillRasterSelectionUniformly.ck||Fill the selected area with a uniform color|RasterIO|GIM-12/fillRasterContiguousRegion.ck||Flood-fill the connected region at a seed pixel|RasterIO|GIM-12/fillRasterMatchingColor.ck||Recolor all matching pixels even if disconnected|RasterIO",
    "GIM-13|GIM-13/blurRasterSelectionLocally.ck||Soften a bright local spot with a box filter|RasterIO|GIM-13/darkenRasterSelectionLocally.ck||Darken only the selected pixel|RasterIO|GIM-13/sharpenRasterSelectionLocally.ck||Sharpen the selected sample against its neighbors|RasterIO",
    "GIM-14|GIM-14/convertRasterRgbToLab.ck||Convert encoded red to D65 Lab|MediaAnalysis|GIM-14/linearizeRasterSrgb.ck||Decode perceptual sRGB values into linear light|MediaAnalysis|GIM-14/convertRasterLabToLch.ck||Convert Lab chromatic axes to chroma and hue|MediaAnalysis",
    "GIM-15|GIM-15/shiftRasterHue.ck||Rotate encoded HSV hue by 120 degrees|RasterIO|GIM-15/warmRasterColorTemperature.ck||Warm neutral gray with opposing red and blue gains|RasterIO|GIM-15/scaleRasterSaturation.ck||Reduce HSV saturation while holding value|RasterIO",
    "GIM-16|GIM-16/sampleRasterPixelColor.ck||Sample the RGBA values at one image coordinate|RasterIO|GIM-16/measureMedianRasterChannel.ck||Sample the median of a regional red channel|RasterIO / MediaAnalysis|GIM-16/countRasterValuesInRange.ck||Count regional samples within an inclusive interval|RasterIO / MediaAnalysis",
    "GIM-17|GIM-17/filterRasterWithMedian.ck||Remove an impulse with a median filter|RasterIO|GIM-17/smoothRasterWithMeanCurvature.ck||Apply one curvature-flow smoothing step|RasterIO|GIM-17/denoiseRasterWithWaveletStages.ck||Soft-threshold multiscale wavelet detail|RasterIO",
    "GIM-18|GIM-18/sharpenRasterWithUnsharpMask.ck||Increase local contrast with an unsharp mask|RasterIO|GIM-18/highPassRasterDetail.ck||Extract high-frequency detail centered on neutral gray|RasterIO|GIM-18/removeRasterImpulseNoise.ck||Remove an isolated noise spike using thresholded median denoising|RasterIO",
    "GIM-19|GIM-19/rippleRasterRadially.ck||Apply concentric radial ripples|RasterIO|GIM-19/twistRasterLocally.ck||Swirl pixels around a local center|RasterIO|GIM-19/distortRasterSpherically.ck||Distort the grid with a spherical radial map|RasterIO",
    "GIM-20|GIM-20/softenRasterWithGlow.ck||Add soft glow based on blurred luminance|RasterIO|GIM-20/renderRasterSupernovaGlow.ck||Draw a radial supernova-style glow|RasterIO|GIM-20/castRasterInnerShadow.ck||Darken the subject at an inward shadow edge|RasterIO",
    "GIM-21|GIM-21/perturbRasterHsvChannels.ck||Add bounded hue, saturation and value noise|RasterIO|GIM-21/perturbRasterCielchChannels.ck||Add noise to CIELCH lightness, chroma and hue|RasterIO|GIM-21/pickRasterNeighborColors.ck||Replace pixels from their immediate neighborhood|RasterIO",
    "GIM-22|GIM-22/detectRasterSobelEdges.ck||Estimate an edge with a Sobel gradient|RasterIO|GIM-22/detectRasterFiniteDifferenceGradient.ck||Measure a gradient with central differences|RasterIO|GIM-22/colorRasterEdgesWithNeon.ck||Tint an edge with a neon-like Sobel response|RasterIO",
    "GIM-23|GIM-23/dilateRasterRedChannel.ck||Grow a bright red region by a one-pixel radius|RasterIO|GIM-23/convolveRasterWithCustomKernel.ck||Smooth a raster with a custom weighted kernel|RasterIO|GIM-23/addRasterPixelValues.ck||Add channel values from two rasters|RasterIO",
    "GIM-24|GIM-24/textureRasterLikeCanvas.ck||Add a weave-like intensity texture to a flat raster|RasterIO|GIM-24/textureRasterLikeTextile.ck||Add a fine textile luminance modulation|RasterIO|GIM-24/stylizeRasterWithImpressionistStrokes.ck||Apply seeded gradient-oriented brush strokes|RasterIO",
    "GIM-25|GIM-25/ageRasterPhotograph.ck||Add vintage tint and shading|RasterIO|GIM-25/stainRasterWithProceduralColor.ck||Place seeded decorative stains|RasterIO|GIM-25/renderRasterChromeStencil.ck||Apply chrome-like tonal remapping|RasterIO",
    "GIM-26|GIM-26/remapRasterRelativeCoordinates.ck||Use a relative offset field to translate a row|RasterIO|GIM-26/remapRasterAbsoluteCoordinates.ck||Reverse a row using absolute source coordinates|RasterIO|GIM-26/blendRasterTextureSeam.ck||Blend opposite edge samples for seamless repetition|RasterIO",
    "GIM-27|GIM-27/paintRasterCellularNoise.ck||Generate cellular distance noise|RasterIO|GIM-27/paintRasterPerlinNoise.ck||Generate coherent Perlin gradient noise|RasterIO|GIM-27/generateRasterGrid.ck||Generate a periodic line grid|RasterIO",
    "GIM-28|GIM-28/convertRasterTextSourceToPaths.ck||Turn editable text into vector glyph outlines|VectorIO|GIM-28/rasterizeTextToImageBuffer.ck||Render a text document to a separate raster image|TextIO / RasterIO|GIM-28/setRasterTextColor.ck||Paint raster text in blue|TextIO / RasterIO",
    "GIM-29|GIM-29/timeRasterSequenceFrames.ck||Store an independent duration for each frame|RasterIO|GIM-29/createRasterSequenceFrames.ck||Append independent image frames to a sequence|RasterIO|GIM-29/duplicateRasterSequenceFrame.ck||Copy a frame into another sequence position|RasterIO",
    "GIM-30|GIM-30/exportRasterImage.ck|%result.png|Export Raster Image|RasterIO",
    "GIM-31|GIM-31/setRasterDpi.ck|$source.tiff:%result.tiff|Set Raster Dpi|RasterIO",
    "GIM-32|GIM-32/blendRasterEffect.ck||Blend raster effect|RasterIO|GIM-32/setRasterEffectOpacity.ck||Set raster effect opacity|RasterIO|GIM-32/chainRasterEffects.ck||Chain raster effects|RasterIO",
    "GIM-34|GIM-34/enumerateFontsForRasterText.ck||List installed font families available to raster text|TextIO|GIM-34/duplicateRasterBrushResource.ck||Copy a raster brush before recoloring it|RasterIO|GIM-34/removeRasterPatternFromCollection.ck||Remove a pattern resource from a caller-owned collection|RasterIO",
    "GIM-35|GIM-35/processRasterHeadlessly.ck||Process a raster image without a window or device|RasterIO|GIM-35/repeatRasterChannelAdjustment.ck||Repeat a small tone change over an image|RasterIO|GIM-35/validateRasterEditInput.ck||Validate pixel arrays and preserve the original raster on failure|RasterIO",
    "GIM-36|GIM-36/alignRasterObjectCenter.ck||Anchor the center of a raster object to a guide|MediaGeometry|GIM-36/alignRasterObjectToRightEdge.ck||Anchor the right edge of a raster object to a guide|MediaGeometry|GIM-36/distributeRasterObjectsEvenly.ck||Distribute four raster positions evenly between reference coordinates|MediaGeometry",
    "BLD-01|BLD-01/createModelScene.ck||Materialize a generated model in an independent scene|ModelSceneLibrary|BLD-01/removeModelScene.ck||Remove a scene snapshot from its library|ModelSceneLibrary|BLD-01/createMultipleModelScenes.ck||Keep two independently managed scenes|ModelSceneLibrary",
    "BLD-02|BLD-02/createModelMeshObject.ck||Attach a generated mesh object to a scene node|ChuGL|BLD-02/shareModelInstanceGeometry.ck||Reuse geometry with independent object placement|ChuGL|BLD-02/cloneModelMeshIndependently.ck||Make an independent copy of editable mesh data|ModelIO",
    "BLD-03|BLD-03/createModelObjectCollection.ck||Create an empty model collection|ModelSceneCollection|BLD-03/addModelObjectToCollection.ck||Reference an object from a collection without reparenting it|ModelSceneCollection|BLD-03/nestModelObjectCollections.ck||Traverse a nested collection hierarchy|ModelSceneCollection",
    "BLD-04|BLD-04/scaleModelObjectByAxis.ck||Scale each local axis independently|ChuGL|BLD-04/readModelLocalCoordinates.ck||Read object coordinates relative to its parent|ChuGL|BLD-04/readModelWorldCoordinates.ck||Derive world coordinates from parent and child positions|ChuGL",
    "BLD-05|BLD-05/assignModelObjectParent.ck||Attach an object under a transform node|ChuGL|BLD-05/detachModelObjectParent.ck||Detach an object from a hierarchy|ChuGL|BLD-05/inheritModelParentTransform.ck||Inherit rotation and scaling from a parent|ChuGL",
    "BLD-06|BLD-06/excludeModelObjectFromView.ck||Exclude one mesh by object identity|ModelSceneCollection|BLD-06/instantiateModelViewLayer.ck||Materialize a programmatically selected view layer|ModelSceneCollection|BLD-06/excludeModelCollectionFromView.ck||Exclude a nested collection from a model view|ModelSceneCollection",
    "BLD-07|BLD-07/createModelCubePrimitive.ck||Create indexed cube geometry|ChuGL|BLD-07/createModelIcospherePrimitive.ck||Subdivide an icosphere twice|ModelIO|BLD-07/createModelTorusPrimitive.ck||Create an indexed torus|ChuGL",
    "BLD-08|BLD-08/inspectModelMeshVertices.ck||Read a mesh vertex by axis|ModelIO|BLD-08/createModelQuadFace.ck||Create a mesh with an editable quadrilateral|ModelIO|BLD-08/readModelMeshFaceIndices.ck||Inspect the vertex indices of a face|ModelIO",
    "BLD-09|BLD-09/fillModelBoundaryFace.ck||Fill a perimeter using existing mesh vertices|ModelIO|BLD-09/extrudeModelMeshFace.ck||Extrude a quad to create a cap and side walls|ModelIO|BLD-09/insetModelMeshFace.ck||Inset a convex face and retain a surrounding border|ModelIO",
    "BLD-10|BLD-10/subdivideModelMeshTriangles.ck||Split each triangle into four using shared midpoints|ModelIO|BLD-10/triangulateModelConcavePolygon.ck||Triangulate a concave polygon in place|ModelIO|BLD-10/quadrangulateModelFace.ck||Split a face into quads around its center|ModelIO",
    "BLD-11|BLD-11/simplifyModelPlanarFaces.ck||Simplify eligible adjacent coplanar faces in one pass|ModelIO|BLD-11/dissolveModelInteriorEdge.ck||Remove a coplanar diagonal while preserving the boundary|ModelIO|BLD-11/weldModelDuplicateVertices.ck||Merge vertices with identical positions and attributes|ModelIO",
    "BLD-12|BLD-12/bisectModelMeshWithPlane.ck||Split the triangles of a mesh along a plane|ModelIO|BLD-12/sectionModelMeshAtPlane.ck||Query the geometric section without editing either triangle|ModelIO|BLD-12/cutModelMeshWithGeometry.ck||Split triangles using a finite convex cutter|ModelIO",
    "BLD-13|BLD-13/setModelEdgeBevelSegments.ck||Add multiple segments across a rounded bevel|ModelIO|BLD-13/setModelEdgeBevelRadius.ck||Set a bevel setback along neighboring edges|ModelIO|BLD-13/bevelModelInteriorEdge.ck||Replace a hard interior edge with a bevel strip|ModelIO",
    "BLD-14|BLD-14/subtractModelSolids.ck||Subtract an overlapping solid from the first mesh|ModelIO|BLD-14/intersectModelSolids.ck||Retain the volume shared by two overlapping solids|ModelIO|BLD-14/xorModelSolids.ck||Keep the volume covered by exactly one of two solids|ModelIO",
    "BLD-15|BLD-15/sampleModelPolylineByDistance.ck||Sample a polyline by its cumulative length|ModelIO|BLD-15/buildModelFromConcaveProfile.ck||Use a concave profile for a closed mesh|ModelIO|BLD-15/sampleModelBezierCurve.ck||Sample a cubic Bézier curve in three dimensions|ModelIO",
    "BLD-16|BLD-16/revolveModelProfile.ck||Sweep a profile through one complete turn|ModelIO|BLD-16/loftModelProfileSections.ck||Join differently sized profile sections with a closed loft|ModelIO|BLD-16/sampleModelNurbsSurface.ck||Build a mesh sampled from a rational control net|ModelIO",
    "BLD-17|BLD-17/extractModelImplicitSurface.ck||Extract a planar isosurface from a sampled scalar grid|ModelIO|BLD-17/setModelIsosurfaceThreshold.ck||Move an isosurface by changing the scalar threshold|ModelIO|BLD-17/fuseModelImplicitFields.ck||Sum two scalar sources before extracting one closed surface|ModelIO",
    "BLD-18|BLD-18/convertModelTextToCurves.ck||Retrieve the Bézier outline of a shaped glyph|VectorIO|BLD-18/triangulateModelTextContours.ck||Convert sampled glyph curves to a planar mesh|ModelIO / VectorIO|BLD-18/extrudeModelGlyphContours.ck||Extrude a letter outline with its interior opening|ModelIO / VectorIO",
    "BLD-19|BLD-19/screwModelProfile.ck||Sweep a profile through two turns with axial rise|ModelIO|BLD-19/skinModelBranchGraph.ck||Build closed volume around a graph of branches|ModelIO|BLD-19/arrayModelMeshWithStep.ck||Make three mesh copies at progressive X offsets|ModelIO",
    "BLD-20|BLD-20/applySinusoidalWaveToModel.ck||Displace mesh height according to a traveling coordinate|ModelIO|BLD-20/taperModelMeshAxially.ck||Vary radial scale along the Z axis|ModelIO|BLD-20/stretchModelMeshAxially.ck||Double vertex distances along one axis|ModelIO",
    "BLD-21|BLD-21/remeshModelWithVoxelSampling.ck||Reconstruct a closed mesh from sampled signed distances|ModelIO|BLD-21/decimateModelByVertexClusters.ck||Reduce a mesh by consolidating nearby vertices in cells|ModelIO|BLD-21/splitModelMeshHardEdges.ck||Disconnect the vertex fans across a sharp crease|ModelIO",
    "BLD-22|BLD-22/computeModelWeightedVertexNormals.ck||Compare area and uniform weighting at an uneven crease|ModelIO|BLD-22/transformModelUvAttribute.ck||Modify stored UV attributes using an affine matrix|ModelIO|BLD-22/replaceModelSkinWeights.ck||Replace dense weights while retaining the existing bone pose|ModelIO",
    "BLD-23|BLD-23/defineModelProceduralFunction.ck||Evaluate a custom scalar function at each vertex|ModelProceduralField|BLD-23/sampleModelProceduralScalarField.ck||Sample a continuous scalar field across a mesh|ModelProceduralField|BLD-23/groupModelVerticesProcedurally.ck||Derive a group of affected vertices from a coordinate predicate|ModelProceduralField",
    "BLD-24|BLD-24/spaceModelPlacementsWithPoissonDisk.ck||Sample placements with a minimum separation|ModelIO|BLD-24/convertModelVerticesToPlacements.ck||Convert mesh vertices into a placement array|ModelIO|BLD-24/placeModelMeshesOnPoints.ck||Materialize one mesh at each explicit point|ModelIO",
    "BLD-25|BLD-25/flattenLocalModelMesh.ck||Flatten a local region toward the brush plane|ModelIO|BLD-25/smoothLocalModelMesh.ck||Smooth a vertex toward its edge neighbors|ModelIO|BLD-25/inflateLocalModelMesh.ck||Inflate a mesh along its local vertex normals|ModelIO",
    "BLD-26|BLD-26/voxelRemeshModelSculpture.ck||Remesh a sculpted closed surface with a voxel grid|ModelIO|BLD-26/refineModelSculptTopologyLocally.ck||Refine edges that meet a sculpt brush region|ModelIO|BLD-26/sculptModelAtHigherResolution.ck||Subdivide before applying a localized sculpt stroke|ModelIO",
    "BLD-27|BLD-27/invertModelSculptProtection.ck||Swap protected and unprotected vertices|ModelSculptMask|BLD-27/featherModelSculptMask.ck||Smooth vertex protection along mesh edges|ModelSculptMask|BLD-27/defineModelVertexSculptMask.ck||Assign explicit protection to individual vertices|ModelSculptMask",
    "BLD-28|BLD-28/sampleModelTextureTexel.ck||Sample normalized color and alpha from a texture|ModelTexturePaint|BLD-28/cloneModelTexturePaint.ck||Clone a colored texel to another image position|ModelTexturePaint|BLD-28/assignModelMeshVertexColors.ck||Assign independent RGBA values to mesh vertices|ModelIO",
    "BLD-29|BLD-29/normalizeModelBoneInfluences.ck||Normalize dense skin weights independently at each vertex|ModelIO|BLD-29/paintModelBoneWeights.ck||Paint half influence for a selected bone|ModelWeightPaint|BLD-29/featherModelWeightsAcrossEdges.ck||Smooth bone weights toward the neighboring vertices|ModelWeightPaint",
    "BLD-30|BLD-30/setModelMaterialMetallicity.ck||Assign a normalized metallic factor|ModelIO|BLD-30/setModelMaterialRoughness.ck||Assign a microfacet roughness factor|ModelIO|BLD-30/setModelMaterialBaseColor.ck||Assign linear RGB to a generated PBR material|ModelIO",
    "BLD-33|BLD-33/sampleModelCheckerTexture.ck||Sample alternating 3D checker cells|ModelIO|BLD-33/sampleModelGradientTexture.ck||Sample a scalar gradient at two positions|ModelIO|BLD-33/sampleModelBrickTexture.ck||Sample mortar and brick interior values|ModelIO",
    "BLD-34|BLD-34/writeAndReadModelTextureCoordinates.ck||Store and retrieve UV coordinates in vertex order|ModelIO|BLD-34/projectModelUvFromLocalCoordinates.ck||Derive planar UVs from local mesh coordinates|ModelUVLayout|BLD-34/rotateModelTextureCoordinates.ck||Rotate UV coordinates before sampling a texture|ModelIO",
    "BLD-35|BLD-35/bindModelPbrNormalMap.ck||Upload a normal texture to an existing PBR material|ModelTextureMaps|BLD-35/bindModelPbrOcclusionMap.ck||Upload an ambient occlusion texture to a PBR material|ModelTextureMaps|BLD-35/deriveModelBumpNormalTexture.ck||Derive a tangent-space normal map from a raster height ramp|ModelTextureMaps",
    "BLD-37|BLD-37/setModelSceneAmbientLight.ck||Set the scene ambient light color|ChuGL|BLD-37/directModelSunLight.ck||Aim a directional light toward a target|ChuGL|BLD-37/configureModelSpotLight.ck||Configure the inner and outer angles of a spotlight|ChuGL",
    "BLD-38|BLD-38/configureModelPerspectiveCamera.ck||Set a camera field of view from film height and focal length|ModelSceneOptics|BLD-38/setModelCameraClipPlanes.ck||Set near and far clipping distances for a camera|ModelSceneOptics|BLD-38/compareModelCameraFocalLengths.ck||Compare the field of view of two focal lengths|ModelSceneOptics",
    "BLD-41|BLD-41/readModelWorldNormalPass.ck||Read a world-space normal from a float target|ModelSurfacePass",
    "BLD-42|BLD-42/bakeModelWorldNormalAtlas.ck||Bake world normals into an RGB UV atlas|ModelUVBake",
    "BLD-43|BLD-43/interpolateModelTranslationKeys.ck||Interpolate translation at a chosen animation time|ModelCurveDriver|BLD-43/insertModelTranslationKeyframe.ck||Insert an intermediate translation key|ModelCurveDriver|BLD-43/removeModelTranslationKeyframe.ck||Remove an intermediate translation key|ModelCurveDriver",
    "BLD-44|BLD-44/sampleModelAnimationNoise.ck||Sample continuous seeded noise for an animation channel|ModelCurveDriver|BLD-44/extrapolateModelChannelWithSlope.ck||Compare slope extension and endpoint hold|ModelCurveDriver|BLD-44/cycleModelAnimationCurve.ck||Compare wrapping and ping-pong curve repetition|ModelCurveDriver",
    "BLD-45|BLD-45/evaluateModelDriverExpression.ck||Derive one model parameter from another using ChucK|ModelCurveDriver|BLD-45/driveModelWithProceduralControl.ck||Map a procedural oscillator sample onto a transform axis|ModelCurveDriver|BLD-45/driveModelTranslationFromCurve.ck||Connect a scalar curve explicitly to a model axis|ModelCurveDriver",
    "BLD-46|BLD-46/createModelBoneAnimationClip.ck||Create and sample a keyframed skeletal clip|ModelIO|BLD-46/reuseModelAnimationClipIndependently.ck||Sample the same clip at two times on independent model snapshots|ModelIO|BLD-46/storeModelAnimationInLibrary.ck||Store independent bone clips by name|ModelClipLibrary",
    "BLD-47|BLD-47/loopModelSkeletalClip.ck||Wrap skeletal clip playback into its next repetition|ModelIO|BLD-47/blendModelSkeletalClips.ck||Blend two compatible poses at an explicit weight|ModelIO|BLD-47/overlapModelAnimationClips.ck||Evaluate an overlap on a timeline with a chosen blend weight|ModelClipSchedule",
    "BLD-48|BLD-48/parentModelSkeletonBones.ck||Connect a child bone to its parent|ModelIO|BLD-48/createGeneratedModelBones.ck||Create bones for a generated skinned mesh|ModelIO|BLD-48/associateModelMeshVerticesWithBones.ck||Assign distinct bone influences to the mesh vertices|ModelIO",
    "BLD-49|BLD-49/evaluateModelForwardKinematics.ck||Evaluate the chain tip after rotating the parent joint|ModelIO|BLD-49/solveModelSpatialInverseKinematics.ck||Move an end effector to a three-dimensional target|ModelIO|BLD-49/solveModelPlanarTwoLinkChain.ck||Solve a two-link planar chain with a chosen bend direction|ModelPlanarIK",
    "BLD-50|BLD-50/orientModelObjectTowardTarget.ck||Orient an object toward a target using an up vector|ModelTransformConstraints|BLD-50/constrainModelLocalScale.ck||Copy only local scale from a target|ModelTransformConstraints|BLD-50/constrainModelLocalPosition.ck||Copy only local position from a target|ModelTransformConstraints",
    "BLD-51|BLD-51/morphModelMeshTowardShape.ck||Morph a mesh halfway toward a compatible shape|ModelShapeKeys|BLD-51/blendModelRelativeShapeKeys.ck||Combine independent relative shape deltas|ModelShapeKeys|BLD-51/shapeModelFacialExpression.ck||Drive a mouth corner with a synthetic facial shape key|ModelShapeKeys",
    "SCR-01|SCR-01/createTextFolio.ck||Create Text Folio|TextFolioLayout|SCR-01/duplicateTextFolio.ck||Duplicate Text Folio|TextFolioLayout",
    "SCR-02|SCR-02/insertFolioPage.ck||Insert Folio Page|TextFolioLayout|SCR-02/duplicateFolioPage.ck||Duplicate Folio Page|TextFolioLayout|SCR-02/removeFolioPage.ck||Remove Folio Page|TextFolioLayout",
    "SCR-03|SCR-03/useFolioPaperFormat.ck||Use Folio Paper Format|TextFolioLayout|SCR-03/orientFolioPaper.ck||Orient Folio Paper|TextFolioLayout|SCR-03/setCustomFolioPaper.ck||Set Custom Folio Paper|TextFolioLayout",
    "SCR-04|SCR-04/renderSingleFolioPage.ck||Render Single Folio Page|TextFolioLayout|SCR-04/renderFacingFolioPages.ck||Render Facing Folio Pages|TextFolioLayout",
    "SCR-05|SCR-05/addFolioRunningHeader.ck||Add Folio Running Header|TextFolioLayout|SCR-05/addFolioRunningFooter.ck||Add Folio Running Footer|TextFolioLayout|SCR-05/applyFolioPageTemplate.ck||Apply Folio Page Template|TextFolioLayout",
    "SCR-06|SCR-06/prefixFolioPageLabels.ck||Prefix Folio Page Labels|TextFolioLayout|SCR-06/restartFolioPageNumbering.ck||Restart Folio Page Numbering|TextFolioLayout|SCR-06/divideFolioIntoSections.ck||Divide Folio Into Sections|TextFolioLayout",
    "SCR-07|SCR-07/setFolioLayerOpacity.ck||Set Folio Layer Opacity|TextFolioLayout|SCR-07/makeFolioLayerNonprinting.ck||Make Folio Layer Nonprinting|TextFolioLayout|SCR-07/reorderFolioLayers.ck||Reorder Folio Layers|TextFolioLayout",
    "SCR-08|SCR-08/attachFolioFrameContent.ck||Attach Folio Frame Content|TextFolioLayout|SCR-08/rotateFolioFrame.ck||Rotate Folio Frame|TextFolioLayout|SCR-08/shapeFolioFrame.ck||Shape Folio Frame|TextFolioLayout",
    "SCR-09|SCR-09/attachFolioRasterImage.ck||Attach Folio Raster Image|TextFolioLayout|SCR-09/attachFolioVectorImage.ck||Attach Folio Vector Image|TextFolioLayout",
    "SCR-10|SCR-10/indentFolioParagraph.ck||Indent Folio Paragraph|TextFolioLayout|SCR-10/padFolioTextFrame.ck||Pad Folio Text Frame|TextFolioLayout|SCR-10/spaceFolioFrameContents.ck||Space Folio Frame Contents|TextFolioLayout",
    "SCR-11|SCR-11/setFolioColumnCount.ck||Set Folio Column Count|TextIO|SCR-11/spaceFolioColumns.ck||Space Folio Columns|TextIO|SCR-11/sizeFolioColumns.ck||Size Folio Columns|TextIO",
    "SCR-12|SCR-12/makeFolioGeometryGrid.ck||Make Folio Geometry Grid|MediaGeometry|SCR-12/makeFolioTypeGrid.ck||Make Folio Type Grid|TextFolioLayout|SCR-12/snapFolioTextBaselines.ck||Snap Folio Text Baselines|TextIO",
    "SCR-13|SCR-13/alignFolioObjectToGuide.ck||Align Folio Object To Guide|MediaGeometry|SCR-13/snapFolioCoordinate.ck||Snap Folio Coordinate|MediaGeometry|SCR-13/placeFolioGuide.ck||Place Folio Guide|MediaGeometry",
    "SCR-14|SCR-14/centerFolioObject.ck||Center Folio Object|MediaGeometry|SCR-14/distributeFolioObjects.ck||Distribute Folio Objects|MediaGeometry|SCR-14/rightAlignFolioObject.ck||Right Align Folio Object|MediaGeometry",
    "SCR-15|SCR-15/fitFolioFrameToImage.ck||Fit Folio Frame To Image|TextIO|SCR-15/fitFolioImageToFrame.ck||Fit Folio Image To Frame|TextIO",
    "SCR-16|SCR-16/selectFolioFontFamily.ck||Select Folio Font Family|TextIO|SCR-16/styleFolioFontVariant.ck||Style Folio Font Variant|TextIO|SCR-16/listFolioFontFamilies.ck||List Folio Font Families|TextIO",
    "SCR-17|SCR-17/measureFolioFontAscent.ck||Measure Folio Font Ascent|TextIO|SCR-17/measureFolioFontDescent.ck||Measure Folio Font Descent|TextIO|SCR-17/measureFolioTextHeight.ck||Measure Folio Text Height|TextIO",
    "SCR-18|SCR-18/setFolioLineSpacing.ck||Set Folio Line Spacing|TextIO|SCR-18/trackFolioLetters.ck||Track Folio Letters|TextIO|SCR-18/spaceFolioWords.ck||Space Folio Words|TextIO",
    "SCR-19|SCR-19/shapeFolioLigatures.ck||Shape Folio Ligatures|TextIO|SCR-19/shapeFolioSmallCaps.ck||Shape Folio Small Caps|TextIO|SCR-19/shapeFolioAlternateGlyphs.ck||Shape Folio Alternate Glyphs|TextIO",
    "SCR-20|SCR-20/lowerFolioSubscript.ck||Lower Folio Subscript|TextIO|SCR-20/raiseFolioSuperscript.ck||Raise Folio Superscript|TextIO|SCR-20/shadowFolioGlyphs.ck||Shadow Folio Glyphs|TextIO",
    "SCR-21|SCR-21/alignFolioParagraph.ck||Align Folio Paragraph|TextIO|SCR-21/justifyFolioParagraph.ck||Justify Folio Paragraph|TextIO|SCR-21/indentFolioFirstLine.ck||Indent Folio First Line|TextIO",
    "SCR-22|SCR-22/breakFolioWordAtSoftHyphen.ck||Break Folio Word At Soft Hyphen|TextIO",
    "SCR-23|SCR-23/renderFolioUnicodeText.ck||Render Folio Unicode Text|TextIO|SCR-23/shapeFolioComplexScript.ck||Shape Folio Complex Script|TextIO|SCR-23/renderFolioBidirectionalText.ck||Render Folio Bidirectional Text|TextIO",
    "SCR-24|SCR-24/continueTextInFolioFrame.ck||Continue Text In Folio Frame|TextIO|SCR-24/continueTextOnFolioPage.ck||Continue Text On Folio Page|TextIO",
    "SCR-25|SCR-25/detectFolioTextOverflow.ck||Detect Folio Text Overflow|TextIO|SCR-25/recoverFolioFlowSpace.ck||Recover Folio Flow Space|TextIO",
    "SCR-26|SCR-26/wrapFolioTextAroundPolygon.ck||Wrap Folio Text Around Polygon|TextIO",
    "SCR-27|SCR-27/reuseFolioCharacterStyle.ck||Reuse Folio Character Style|TextIO",
    "SCR-28|SCR-28/inheritFolioParagraphStyle.ck||Inherit Folio Paragraph Style|TextIO|SCR-28/composeFolioParagraphStyle.ck||Compose Folio Paragraph Style|TextIO|SCR-28/updateManyFolioParagraphs.ck||Update Many Folio Paragraphs|TextIO",
    "SCR-29|SCR-29/bulletFolioListItems.ck||Bullet Folio List Items|TextIO|SCR-29/numberFolioListItems.ck||Number Folio List Items|TextIO|SCR-29/enlargeFolioInitial.ck||Enlarge Folio Initial|TextIO",
    "SCR-30|SCR-30/assembleFolioEndnotes.ck||Assemble Folio Endnotes|TextFolioNotes|SCR-30/placeFolioFootnotes.ck||Place Folio Footnotes|TextFolioNotes|SCR-30/renumberFolioNoteMarkers.ck||Renumber Folio Note Markers|TextFolioNotes",
    "SCR-31|SCR-31/countFolioTableRows.ck||Count Folio Table Rows|TextFolioImage|SCR-31/countFolioTableColumns.ck||Count Folio Table Columns|TextFolioImage|SCR-31/editFolioTableCell.ck||Edit Folio Table Cell|TextFolioImage",
    "SCR-32|SCR-32/weightFolioTableColumns.ck||Weight Folio Table Columns|TextFolioImage|SCR-32/setFolioTableRowHeight.ck||Set Folio Table Row Height|TextFolioImage|SCR-32/distributeFolioTableCells.ck||Distribute Folio Table Cells|TextFolioImage",
    "SCR-33|SCR-33/splitFolioTableCell.ck||Split Folio Table Cell|TextFolioImage|SCR-33/spanFolioTableRows.ck||Span Folio Table Rows|TextFolioImage|SCR-33/spanFolioTableColumns.ck||Span Folio Table Columns|TextFolioImage",
    "SCR-34|SCR-34/padFolioTableCell.ck||Pad Folio Table Cell|TextFolioImage|SCR-34/backgroundFolioTableCell.ck||Background Folio Table Cell|TextFolioImage|SCR-34/alignFolioTableCell.ck||Align Folio Table Cell|TextFolioImage",
    "SCR-35|SCR-35/copyFolioFlowIntoCell.ck||Copy Folio Flow Into Cell|TextFolioImage|SCR-35/styleFolioTableText.ck||Style Folio Table Text|TextFolioImage",
    "SCR-36|SCR-36/reuseFolioTableSettings.ck||Reuse Folio Table Settings|TextFolioImage|SCR-36/reuseFolioCellSettings.ck||Reuse Folio Cell Settings|TextFolioImage",
    "SCR-44|SCR-44/embedFolioImage.ck||Embed Folio Image|TextFolioImage",
    "SCR-45|SCR-45/cropFolioImageCopy.ck||Crop Folio Image Copy|TextFolioImage|SCR-45/centerFolioImageWithinFrame.ck||Center Folio Image Within Frame|TextFolioImage|SCR-45/scaleFolioImageToFrame.ck||Scale Folio Image To Frame|TextFolioImage",
    "SCR-47|SCR-47/setFolioImageFrameShape.ck||Set Folio Image Frame Shape|TextFolioImage|SCR-47/maskFolioImageAlpha.ck||Mask Folio Image Alpha|TextFolioImage|SCR-47/clipFolioImageToVectorPath.ck||Clip Folio Image To Vector Path|TextFolioImage",
    "SCR-50|SCR-50/convertFolioHsvToRgb.ck||Convert Folio Hsv To Rgb|TextFolioImage|SCR-50/packFolioRgbColor.ck||Pack Folio Rgb Color|TextFolioImage",
    "SCR-51|SCR-51/representFolioCmyk.ck||Represent Folio Cmyk|TextFolioPalette|SCR-51/convertFolioCmykToRgb.ck||Convert Folio Cmyk To Rgb|TextFolioPalette",
    "SCR-52|SCR-52/nameFolioSpotSwatch.ck||Name Folio Spot Swatch|TextFolioPalette",
    "SCR-56|SCR-56/resolveFolioNamedColor.ck||Resolve Folio Named Color|TextFolioPalette|SCR-56/manageFolioSwatches.ck||Manage Folio Swatches|TextFolioPalette|SCR-56/reuseFolioSwatches.ck||Reuse Folio Swatches|TextFolioPalette / FolioGraphics",
    "SCR-64|SCR-64/exportCompletePdf.ck|%result.pdf|Export Complete Pdf|TextIO",
    "SCR-66|SCR-66/embedPdfFont.ck|%result.pdf|Embed Pdf Font|TextIO",
    "SCR-67|SCR-67/compressPdfStreams.ck|%result.pdf|Compress Pdf Streams|TextIO",
    "SCR-68|SCR-68/bookmarkPdfPages.ck|%result.pdf|Bookmark Pdf Pages|TextIO",
    "SCR-71|SCR-71/buildFolioContents.ck||Build Folio Contents|TextFolioIndex|SCR-71/buildFolioSubjectIndex.ck||Build Folio Subject Index|TextFolioIndex",
    "SCR-72|SCR-72/numberFolioPages.ck||Number Folio Pages|TextIO|SCR-72/numberFolioSections.ck||Number Folio Sections|TextIO|SCR-72/updateFolioPageReference.ck||Update Folio Page Reference|TextFolioIndex",
    "SCR-73|SCR-73/drawQrCode.ck|%result.svg|Draw Qr Code|FolioCode",
    "SCR-76|SCR-76/drawFolioBarChart.ck|%result.svg|Draw Folio Bar Chart|FolioGraphics",
    "SCR-83|SCR-83/reuseFolioComposition.ck||Reuse Folio Composition|FolioBatch / TextFolioLayout",
    "SCR-84|SCR-84/reuseFolioPaletteColor.ck||Reuse Folio Palette Color|TextFolioPalette",
    "SCR-85|SCR-85/makeFolioFromStructuredRows.ck||Make Folio From Structured Rows|FolioBatch",
    "SCR-86|SCR-86/exportFolioBatch.ck|%result.pdf:%other.pdf|Export Folio Batch|FolioBatch",
    "SCR-87|SCR-87/backupNativeFolio.ck|%result.ckfolio:%other.ckfolio|Backup Native Folio|FolioBatch",
    "SCR-88|SCR-88/checkFolioStructure.ck||Check Folio Structure|FolioBatch",
    "KDN-01|KDN-01/createVideoProject.ck||Create Video Project|VideoTimeline|KDN-01/duplicateVideoProject.ck||Duplicate Video Project|VideoTimeline",
    "KDN-02|KDN-02/setVideoProfileResolution.ck||Set Video Profile Resolution|VideoTimeline|KDN-02/setVideoPixelAspectRatio.ck||Set Video Pixel Aspect Ratio|VideoTimeline|KDN-02/useRationalVideoFrameRate.ck||Use Rational Video Frame Rate|VideoTimeline",
    "KDN-03|KDN-03/addVideoTimelineAudioAsset.ck||Add Video Timeline Audio Asset|VideoTimeline|KDN-03/addVideoTimelineStill.ck||Add Video Timeline Still|VideoTimeline|KDN-03/generateVideoTimelineGraphic.ck||Generate Video Timeline Graphic|VideoTimeline",
    "KDN-04|KDN-04/organizeVideoTimelineSources.ck||Organize Video Timeline Sources|VideoTimeline|KDN-04/useStableVideoSourceIds.ck||Use Stable Video Source Ids|VideoTimeline",
    "KDN-05|KDN-05/reuseVideoTimelineSource.ck||Reuse Video Timeline Source|VideoTimeline|KDN-05/saveVideoIntervalAsCompound.ck||Save Video Interval As Compound|VideoTimeline",
    "KDN-06|KDN-06/generateVideoTimelineProxy.ck||Generate Video Timeline Proxy|VideoTimeline|KDN-06/useVideoTimelineProxy.ck||Use Video Timeline Proxy|VideoTimeline",
    "KDN-07|KDN-07/convertVideoFramesToTime.ck||Convert Video Frames To Time|VideoTimeline|KDN-07/assembleVideoTimeline.ck||Assemble Video Timeline|VideoTimeline|KDN-07/placeVideoTimelineInterval.ck||Place Video Timeline Interval|VideoTimeline",
    "KDN-08|KDN-08/addVideoTimelineTrack.ck||Add Video Timeline Track|VideoTimeline|KDN-08/hideVideoTimelineTrack.ck||Hide Video Timeline Track|VideoTimeline|KDN-08/reorderVideoTimelineTracks.ck||Reorder Video Timeline Tracks|VideoTimeline",
    "KDN-09|KDN-09/createVideoTimelineAudioTrack.ck||Create Video Timeline Audio Track|VideoTimeline|KDN-09/reorderVideoTimelineAudioTracks.ck||Reorder Video Timeline Audio Tracks|VideoTimeline|KDN-09/mixVideoTimelineAudioTracks.ck||Mix Video Timeline Audio Tracks|VideoTimeline",
    "KDN-10|KDN-10/positionVideoTimelineRegion.ck||Position Video Timeline Region|VideoTimeline|KDN-10/measureVideoTimelineRegion.ck||Measure Video Timeline Region|VideoTimeline|KDN-10/offsetVideoTimelineRegionSource.ck||Offset Video Timeline Region Source|VideoTimeline",
    "KDN-11|KDN-11/keepVideoTimelinesIndependent.ck||Keep Video Timelines Independent|VideoTimelineEdit",
    "KDN-12|KDN-12/nestVideoTimeline.ck||Nest Video Timeline|VideoTimelineEdit",
    "KDN-13|KDN-13/moveLinkedVideoAndAudio.ck||Move Linked Video And Audio|VideoTimelineEdit",
    "KDN-14|KDN-14/markVideoTimelinePoint.ck||Mark Video Timeline Point|VideoTimelineEdit|KDN-14/categorizeVideoTimelineMarker.ck||Categorize Video Timeline Marker|VideoTimelineEdit|KDN-14/markVideoTimelineRange.ck||Mark Video Timeline Range|VideoTimelineEdit",
    "KDN-15|KDN-15/duplicateVideoTimelineRegion.ck||Duplicate Video Timeline Region|VideoTimelineEdit|KDN-15/removeVideoTimelineRegion.ck||Remove Video Timeline Region|VideoTimelineEdit|KDN-15/cutVideoTimelineRegion.ck||Cut Video Timeline Region|VideoTimelineEdit",
    "KDN-16|KDN-16/changeVideoSourceInPoint.ck||Change Video Source In Point|VideoTimelineEdit|KDN-16/changeVideoSourceOutPoint.ck||Change Video Source Out Point|VideoTimelineEdit",
    "KDN-17|KDN-17/rippleDeleteVideoFrames.ck||Ripple Delete Video Frames|VideoTimelineEdit",
    "KDN-18|KDN-18/rollVideoEditPoint.ck||Roll Video Edit Point|VideoTimelineEdit",
    "KDN-19|KDN-19/slipVideoSourceWindow.ck||Slip Video Source Window|VideoTimelineEdit",
    "KDN-20|KDN-20/insertVideoFramesIntoRegion.ck||Insert Video Frames Into Region|VideoTimelineEdit|KDN-20/overwriteVideoFramesWithinRegion.ck||Overwrite Video Frames Within Region|VideoTimelineEdit",
    "KDN-21|KDN-21/extractTimelineAudioFromVideo.ck|$source.mkv:%result.wav|Extract Timeline Audio From Video|VideoIO / AudioIO",
    "KDN-22|KDN-22/synchronizeVideoCameraOrigins.ck||Synchronize Video Camera Origins|VideoTimelineSync|KDN-22/selectVideoCameraOverTime.ck||Select Video Camera Over Time|VideoTimelineSync",
    "KDN-23|KDN-23/alignCamerasByAudio.ck||Align Cameras By Audio|VideoTimelineSync",
    "KDN-24|KDN-24/speedUpVideo.ck||Speed Up Video|VideoTimelineRetime|KDN-24/slowDownVideo.ck||Slow Down Video|VideoTimelineRetime",
    "KDN-25|KDN-25/reverseVideoFrames.ck||Reverse Video Frames|VideoTimelineRetime",
    "KDN-26|KDN-26/remapVideoTimeWithKeyframes.ck||Remap Video Time With Keyframes|VideoTimelineRetime",
    "KDN-27|KDN-27/freezeVideoFrame.ck||Freeze Video Frame|VideoTimelineRetime",
    "KDN-28|KDN-28/convertVideoSourceFrameRate.ck||Convert Video Source Frame Rate|VideoTimelineRetime",
    "KDN-29|KDN-29/blendAdjacentVideoFrames.ck||Blend Adjacent Video Frames|VideoTimelineRetime|KDN-29/holdSourceVideoFrames.ck||Hold Source Video Frames|VideoTimelineRetime",
    "KDN-30|KDN-30/stretchVideoAudioAtFixedPitch.ck||Stretch Video Audio At Fixed Pitch|VideoTimelineRetime",
    "KDN-31|KDN-31/crossfadeVideoFrames.ck||Crossfade Video Frames|VideoTimelineComposite|KDN-31/fadeInVideoSource.ck||Fade In Video Source|VideoTimelineComposite|KDN-31/fadeOutVideoSource.ck||Fade Out Video Source|VideoTimelineComposite",
    "KDN-32|KDN-32/wipeVideoLinearly.ck||Wipe Video Linearly|VideoTimelineComposite|KDN-32/wipeVideoRadially.ck||Wipe Video Radially|VideoTimelineComposite|KDN-32/wipeVideoWithDiamond.ck||Wipe Video With Diamond|VideoTimelineComposite",
    "KDN-33|KDN-33/mapTwoVideoFramesToMeshes.ck||Map Two Video Frames To Meshes|VideoTextureComposite|KDN-33/blendVideoWithGrayscaleMask.ck||Blend Video With Grayscale Mask|VideoTimelineComposite|KDN-33/transitionVideoByLuminance.ck||Transition Video By Luminance|VideoTimelineComposite",
    "KDN-34|KDN-34/overlayTranslucentVideo.ck||Overlay Translucent Video|VideoTimelineComposite|KDN-34/crossfadeTransparentVideo.ck||Crossfade Transparent Video|VideoTimelineComposite",
    "KDN-35|KDN-35/screenVideoFrames.ck||Screen Video Frames|VideoTimelineComposite|KDN-35/multiplyVideoFrames.ck||Multiply Video Frames|VideoTimelineComposite|KDN-35/blendVideoByAddition.ck||Blend Video By Addition|VideoTimelineComposite",
    "KDN-36|KDN-36/positionVideoOverlay.ck||Position Video Overlay|VideoTimelineComposite|KDN-36/resizeVideoOverlaySource.ck||Resize Video Overlay Source|VideoTimelineComposite",
    "KDN-37|KDN-37/zoomVideoFrame.ck||Zoom Video Frame|VideoTimelineComposite|KDN-37/rotateVideoFrame.ck||Rotate Video Frame|VideoTimelineComposite|KDN-37/translateVideoFrame.ck||Translate Video Frame|VideoTimelineComposite",
    "KDN-38|KDN-38/associateVideoTransitionSources.ck||Associate Video Transition Sources|VideoTimelineComposite|KDN-38/compositeOverlappingVideoTracks.ck||Composite Overlapping Video Tracks|VideoTimelineComposite|KDN-38/orderVideoCompositeTracks.ck||Order Video Composite Tracks|VideoTimelineComposite",
    "KDN-39|KDN-39/brightenVideoFrame.ck||Brighten Video Frame|VideoFrameComposite|KDN-39/changeVideoFrameGamma.ck||Change Video Frame Gamma|VideoFrameComposite|KDN-39/changeVideoFrameContrast.ck||Change Video Frame Contrast|VideoFrameComposite",
    "KDN-40|KDN-40/tintVideoFrame.ck||Tint Video Frame|VideoFrameComposite|KDN-40/warmVideoFrame.ck||Warm Video Frame|VideoFrameComposite|KDN-40/balanceVideoFrameWhite.ck||Balance Video Frame White|VideoFrameComposite",
    "KDN-41|KDN-41/desaturateVideoFrame.ck||Desaturate Video Frame|VideoFrameEffects|KDN-41/saturateVideoFrame.ck||Saturate Video Frame|VideoFrameEffects|KDN-41/rotateVideoFrameHue.ck||Rotate Video Frame Hue|VideoFrameEffects",
    "KDN-42|KDN-42/applyVideoRgbCurve.ck||Apply Video Rgb Curve|VideoFrameEffects|KDN-42/applyVideoChannelCurves.ck||Apply Video Channel Curves|VideoFrameEffects",
    "KDN-43|KDN-43/liftVideoShadows.ck||Lift Video Shadows|VideoFrameEffects|KDN-43/liftVideoMidtones.ck||Lift Video Midtones|VideoFrameEffects|KDN-43/liftVideoHighlights.ck||Lift Video Highlights|VideoFrameEffects",
    "KDN-44|KDN-44/applyVideoLookupTable.ck||Apply Video Lookup Table|VideoFrameEffects|KDN-44/applyMaskedVideo3dLut.ck||Apply Masked Video3d Lut|VideoFrameEffects",
    "KDN-45|KDN-45/correctVideoColorWithMask.ck||Correct Video Color With Mask|VideoFrameEffects|KDN-45/replaceVideoColorRange.ck||Replace Video Color Range|VideoFrameEffects",
    "KDN-46|KDN-46/convertVideoColorComponents.ck||Convert Video Color Components|VideoFrameEffects|KDN-46/convertVideoTransferCurve.ck||Convert Video Transfer Curve|VideoFrameEffects|KDN-46/convertVideoSdrProfile.ck||Convert Video Sdr Profile|VideoFrameEffects",
    "KDN-47|KDN-47/blurVideoGaussian.ck||Blur Video Gaussian|VideoFrameEffects|KDN-47/filterVideoMedian.ck||Filter Video Median|VideoFrameEffects|KDN-47/blurVideoDirectionally.ck||Blur Video Directionally|VideoFrameEffects",
    "KDN-48|KDN-48/sharpenVideoFrame.ck||Sharpen Video Frame|VideoFrameEffects|KDN-48/applyVideoUnsharpMask.ck||Apply Video Unsharp Mask|VideoFrameEffects|KDN-48/extractVideoHighFrequencyDetail.ck||Extract Video High Frequency Detail|VideoFrameEffects",
    "KDN-49|KDN-49/addVideoGrain.ck||Add Video Grain|VideoFrameEffects|KDN-49/addVideoRandomNoise.ck||Add Video Random Noise|VideoFrameEffects|KDN-49/denoiseVideoFrame.ck||Denoise Video Frame|VideoFrameEffects",
    "KDN-50|KDN-50/offsetVideoColorChannels.ck||Offset Video Color Channels|VideoFrameEffects|KDN-50/addVideoLensFlare.ck||Add Video Lens Flare|VideoFrameEffects|KDN-50/vignetteVideoFrame.ck||Vignette Video Frame|VideoFrameEffects",
    "KDN-51|KDN-51/scaleVideoAroundCenter.ck||Scale Video Around Center|VideoFrameHistory / VideoFrameMotion|KDN-51/rotateVideoAroundCenter.ck||Rotate Video Around Center|VideoFrameHistory / VideoFrameMotion|KDN-51/translateVideoWithOffsets.ck||Translate Video With Offsets|VideoFrameHistory / VideoFrameMotion",
    "KDN-52|KDN-52/displaceVideoFramePixels.ck||Displace Video Frame Pixels|VideoFrameHistory / VideoFrameMotion|KDN-52/waveVideoFrame.ck||Wave Video Frame|VideoFrameHistory / VideoFrameMotion|KDN-52/deformVideoFrame.ck||Deform Video Frame|VideoFrameHistory / VideoFrameMotion",
    "KDN-53|KDN-53/posterizeVideoFrame.ck||Posterize Video Frame|VideoFrameHistory / VideoFrameMotion|KDN-53/detectVideoFrameEdges.ck||Detect Video Frame Edges|VideoFrameHistory / VideoFrameMotion|KDN-53/cartoonVideoFrame.ck||Cartoon Video Frame|VideoFrameHistory / VideoFrameMotion",
    "KDN-54|KDN-54/strobeVideoFrames.ck||Strobe Video Frames|VideoFrameHistory / VideoFrameMotion|KDN-54/trailVideoFrames.ck||Trail Video Frames|VideoFrameHistory / VideoFrameMotion|KDN-54/persistVideoFrames.ck||Persist Video Frames|VideoFrameHistory / VideoFrameMotion",
    "KDN-55|KDN-55/deflickerVideoFrames.ck||Deflicker Video Frames|VideoFrameHistory / VideoFrameMotion|KDN-55/reconstructVideoScanlines.ck||Reconstruct Video Scanlines|VideoFrameHistory / VideoFrameMotion|KDN-55/stabilizeVideoTranslation.ck||Stabilize Video Translation|VideoFrameHistory / VideoFrameMotion",
    "KDN-57|KDN-57/keyVideoGreenScreen.ck||Key Video Green Screen|VideoFrameHistory / VideoFrameMotion",
    "KDN-58|KDN-58/keyVideoByLuminance.ck||Key Video By Luminance|VideoFrameHistory / VideoFrameMotion",
    "KDN-59|KDN-59/maskVideoWithCustomCoverage.ck||Mask Video With Custom Coverage|VideoFrameHistory / VideoFrameMotion|KDN-59/maskVideoWithEllipse.ck||Mask Video With Ellipse|VideoFrameHistory / VideoFrameMotion|KDN-59/maskVideoWithRectangle.ck||Mask Video With Rectangle|VideoFrameHistory / VideoFrameMotion",
    "KDN-60|KDN-60/animateVectorVideoMatte.ck|$progress.curve|Animate Vector Video Matte|VideoFrameHistory / VideoFrameMotion",
    "KDN-61|KDN-61/detectVideoRegionMotion.ck||Detect Video Region Motion|VideoFrameHistory / VideoFrameMotion|KDN-61/trackVideoRegionAcrossFrames.ck||Track Video Region Across Frames|VideoFrameHistory / VideoFrameMotion",
    "KDN-63|KDN-63/limitVideoEffectToMask.ck||Limit Video Effect To Mask|VideoCaptionCue / VideoTimelineSync",
    "KDN-64|KDN-64/formatVideoTitleText.ck||Format Video Title Text|VideoCaptionCue / VideoTimelineSync|KDN-64/renderVideoTitleText.ck||Render Video Title Text|VideoCaptionCue / VideoTimelineSync|KDN-64/chooseVideoTitleFont.ck||Choose Video Title Font|VideoCaptionCue / VideoTimelineSync",
    "KDN-65|KDN-65/addVideoTitleShape.ck||Add Video Title Shape|VideoCaptionCue / VideoTimelineSync|KDN-65/addVideoTitleBackground.ck||Add Video Title Background|VideoCaptionCue / VideoTimelineSync|KDN-65/shadowVideoTitleGraphic.ck||Shadow Video Title Graphic|VideoCaptionCue / VideoTimelineSync",
    "KDN-66|KDN-66/fadeVideoTitleOverlay.ck||Fade Video Title Overlay|VideoCaptionCue / VideoTimelineSync|KDN-66/transformVideoTitleOverTime.ck||Transform Video Title Over Time|VideoCaptionCue / VideoTimelineSync|KDN-66/animateVideoTitleOpacityCurve.ck||Animate Video Title Opacity Curve|VideoCaptionCue / VideoTimelineSync",
    "KDN-68|KDN-68/positionVideoCaptionCue.ck||Position Video Caption Cue|VideoCaptionCue / VideoTimelineSync|KDN-68/styleVideoCaptionText.ck||Style Video Caption Text|VideoCaptionCue / VideoTimelineSync|KDN-68/renderVideoCaptionText.ck||Render Video Caption Text|VideoCaptionCue / VideoTimelineSync",
    "KDN-69|KDN-69/readVideoSrtCaption.ck|$captions.srt|Read Video Srt Caption|SubtitleIO / VideoIO",
    "KDN-74|KDN-74/generateUniformVideoFrame.ck||Generate Uniform Video Frame|VideoCaptionCue / VideoTimelineSync|KDN-74/generateVideoColorBars.ck||Generate Video Color Bars|VideoCaptionCue / VideoTimelineSync|KDN-74/generateSeededVideoNoise.ck||Generate Seeded Video Noise|VideoCaptionCue / VideoTimelineSync",
    "KDN-75|KDN-75/formatVideoFrameCounter.ck||Format Video Frame Counter|VideoCaptionCue / VideoTimelineSync|KDN-75/formatVideoCountdown.ck||Format Video Countdown|VideoCaptionCue / VideoTimelineSync|KDN-75/formatVideoDropFrameTimecode.ck||Format Video Drop Frame Timecode|VideoCaptionCue / VideoTimelineSync",
    "KDN-77|KDN-77/fadeVideoAudio.ck||Fade Video Audio|AudioWaveDynamics|KDN-77/setVideoAudioGain.ck||Set Video Audio Gain|AudioWaveDynamics|KDN-77/normalizeVideoAudio.ck||Normalize Video Audio|AudioWaveDynamics",
    "KDN-78|KDN-78/gateVideoAudio.ck||Gate Video Audio|AudioWaveDynamics|KDN-78/limitVideoAudio.ck||Limit Video Audio|AudioWaveDynamics|KDN-78/compressVideoAudio.ck||Compress Video Audio|AudioWaveDynamics",
    "KDN-79|KDN-79/filterVideoSoundtrack.ck||Filter Video Soundtrack|AudioWaveEqualizer|KDN-79/equalizeVideoSoundtrack.ck||Equalize Video Soundtrack|AudioWaveEqualizer",
    "KDN-80|KDN-80/echoVideoSoundtrack.ck||Echo Video Soundtrack|AudioWaveEffects|KDN-80/reverbVideoSoundtrack.ck||Reverb Video Soundtrack|AudioWaveEffects|KDN-80/delayVideoSoundtrack.ck||Delay Video Soundtrack|AudioWaveEffects",
    "KDN-81|KDN-81/balanceVideoSoundtrack.ck||Balance Video Soundtrack|AudioWaveSpatial|KDN-81/setVideoStereoWidth.ck||Set Video Stereo Width|AudioWaveSpatial|KDN-81/panVideoSoundtrack.ck||Pan Video Soundtrack|AudioWaveSpatial",
    "KDN-82|KDN-82/remapVideoAudioChannels.ck||Remap Video Audio Channels|AudioWaveSpatial|KDN-82/extractVideoAudioChannel.ck||Extract Video Audio Channel|AudioWaveSpatial|KDN-82/convertVideoAudioChannelCount.ck||Convert Video Audio Channel Count|AudioWaveSpatial",
    "KDN-83|KDN-83/exportEntireVideoTimeline.ck|%result.mkv|Export Entire Video Timeline|VideoTimelineExport",
    "KDN-84|KDN-84/exportIndependentVideoSequences.ck|%result.mkv:%other.mkv|Export Independent Video Sequences|VideoTimelineExport",
    "KDN-85|KDN-85/chooseVideoCodec.ck|$source.mkv:%result.mp4|Choose Video Codec|VideoIO",
    "KDN-86|KDN-86/setVideoEncoderThreads.ck|$source.mkv:%result.mp4|Set Video Encoder Threads|VideoIO",
    "KDN-87|KDN-87/exportSeparateVideoAudio.ck|%result.wav|Export Separate Video Audio|AudioIO",
    "KDN-88|KDN-88/exportVideoFrames.ck|%frame|Export Video Frames|VideoTimelineExport",
    "KDN-90|KDN-90/chainVideoEffects.ck||Chain video effects|VideoFrameChain|KDN-90/bypassVideoChain.ck||Bypass video chain|VideoFrameChain|KDN-90/toggleVideoEffect.ck||Toggle video effect|VideoFrameChain",
    "KDN-91|KDN-91/interpolateVideoEffectParameter.ck||Interpolate Video Effect Parameter|KeyframeIO|KDN-91/keyframeVideoEffect.ck||Keyframe video effect|VideoFrameChain",
    "KDN-93|KDN-93/cacheProcessedVideoFrame.ck||Cache Processed Video Frame|VideoFrameChain|KDN-93/reuseCachedVideoFrame.ck||Reuse Cached Video Frame|VideoFrameChain",
    "KDN-94|KDN-94/backupVideoFile.ck|$source.mkv:%result.mkv|Backup Video File|MediaAnalysis",
    "KDN-95|KDN-95/queueVideoRenders.ck|%result.mkv:%other.mkv|Queue Video Renders|VideoTimelineBatch",
    "ARD-01|ARD-01/createMediaTimelineSession.ck||Create Media Timeline Session|MediaTimelineSession|ARD-01/copyMediaTimelineSession.ck||Copy Media Timeline Session|MediaTimelineSession",
    "ARD-02|ARD-02/configureMediaSessionSampleRate.ck||Configure Media Session Sample Rate|MediaTimelineSession|ARD-02/configureMediaSessionChannels.ck||Configure Media Session Channels|MediaTimelineSession|ARD-02/configureMediaSessionTempo.ck||Configure Media Session Tempo|MediaTimelineSession",
    "ARD-03|ARD-03/restoreMediaSessionSnapshot.ck||Restore Media Session Snapshot|MediaTimelineSession|ARD-03/snapshotMediaSession.ck||Snapshot Media Session|MediaTimelineSession",
    "ARD-05|ARD-05/registerMediaSessionAudioSource.ck||Register Media Session Audio Source|MediaTimelineSession|ARD-05/registerMediaSessionMidiSource.ck||Register Media Session Midi Source|MediaTimelineSession|ARD-05/referenceMediaSessionSource.ck||Reference Media Session Source|MediaTimelineSession",
    "ARD-06|ARD-06/inspectMediaSessionTitle.ck|$report.json|Inspect Media Session Title|ChucK",
    "ARD-07|ARD-07/checkTransferredMediaAsset.ck|$source.wav:$copy.wav|Check Transferred Media Asset|AudioWaveMeter",
    "ARD-08|ARD-08/addMediaMidiTrack.ck||Add Media Midi Track|MediaTimelineSession|ARD-08/addMediaMonoTrack.ck||Add Media Mono Track|MediaTimelineSession|ARD-08/addMediaAudioTrack.ck||Add Media Audio Track|MediaTimelineSession",
    "ARD-09|ARD-09/setMediaRegionDuration.ck||Set Media Region Duration|MediaTimelineSession|ARD-09/positionMediaRegion.ck||Position Media Region|MediaTimelineSession|ARD-09/placeMediaAudioRegion.ck||Place Media Audio Region|MediaTimelineSession",
    "ARD-10|ARD-10/copyMediaPlaylist.ck||Copy Media Playlist|MediaTimelineSession|ARD-10/editAlternateMediaPlaylist.ck||Edit Alternate Media Playlist|MediaTimelineSession|ARD-10/switchMediaPlaylists.ck||Switch Media Playlists|MediaTimelineSession",
    "ARD-11|ARD-11/deleteMediaRegion.ck||Delete Media Region|MediaTimelineSession|ARD-11/trimMediaRegion.ck||Trim Media Region|MediaTimelineSession|ARD-11/splitMediaRegion.ck||Split Media Region|MediaTimelineSession",
    "ARD-12|ARD-12/rippleDeleteMediaInterval.ck||Ripple Delete Media Interval|MediaTimelineSession",
    "ARD-13|ARD-13/overlapMediaRegions.ck||Overlap Media Regions|MediaTimelineRender|ARD-13/mixOverlappingMediaRegions.ck||Mix Overlapping Media Regions|MediaTimelineRender|ARD-13/setMediaRegionOpacity.ck||Set Media Region Opacity|MediaTimelineRender",
    "ARD-14|ARD-14/fadeMediaRegionIn.ck||Fade Media Region In|MediaTimelineRender|ARD-14/setMediaRegionGain.ck||Set Media Region Gain|MediaTimelineRender|ARD-14/automateMediaRegionEnvelope.ck||Automate Media Region Envelope|MediaTimelineRender",
    "ARD-15|ARD-15/groupMediaRegions.ck||Group Media Regions|MediaTimelineSession|ARD-15/ungroupMediaRegions.ck||Ungroup Media Regions|MediaTimelineSession",
    "ARD-16|ARD-16/placeCapturedMidi.ck||Place captured midi|MediaTimelineTakes|ARD-16/recordTimelineAudio.ck||Record timeline audio|MediaTimelineTakes|ARD-16/recordTimelineTracks.ck||Record timeline tracks|MediaTimelineTakes",
    "ARD-17|ARD-17/punchOutAudio.ck||Punch out audio|MediaTimelineTakes|ARD-17/punchInAudio.ck||Punch in audio|MediaTimelineTakes",
    "ARD-18|ARD-18/cycleAudioRecording.ck||Cycle audio recording|MediaTimelineTakes|ARD-18/selectAlternateTake.ck||Select alternate take|MediaTimelineTakes",
    "ARD-19|ARD-19/compAudioTakes.ck||Comp audio takes|MediaTimelineTakes",
    "ARD-20|ARD-20/gateTimelineCapture.ck||Gate timeline capture|MediaTimelineTakes|ARD-20/triggerTimelineCapture.ck||Trigger timeline capture|MediaTimelineTakes|ARD-20/scheduleTimelineCapture.ck||Schedule timeline capture|MediaTimelineTakes",
    "ARD-21|ARD-21/monitorDryInput.ck||Monitor dry input|MediaTimelineMonitor|ARD-21/monitorProcessedInput.ck||Monitor processed input|MediaTimelineMonitor|ARD-21/monitorRecordedTake.ck||Monitor recorded take|MediaTimelineMonitor",
    "ARD-22|ARD-22/captureRawMixerInput.ck||Capture Raw Mixer Input|MediaTimelineMixer / MediaMixerGroup|ARD-22/captureProcessedMixerInput.ck||Capture Processed Mixer Input|MediaTimelineMixer / MediaMixerGroup",
    "ARD-23|ARD-23/patchSoftwareMidiPort.ck||Patch Software Midi Port|MediaMidiPatch|ARD-23/routeHostAudioThroughMixer.ck||Route Host Audio Through Mixer|MediaTimelineMixer / MediaMixerGroup|ARD-23/repatchMixerConnection.ck||Repatch Mixer Connection|MediaTimelineMixer / MediaMixerGroup",
    "ARD-24|ARD-24/routeMixerMasterBus.ck||Route Mixer Master Bus|MediaTimelineMixer / MediaMixerGroup|ARD-24/routeMixerMonitorBus.ck||Route Mixer Monitor Bus|MediaTimelineMixer / MediaMixerGroup|ARD-24/routeMixerSubgroupBus.ck||Route Mixer Subgroup Bus|MediaTimelineMixer / MediaMixerGroup",
    "ARD-25|ARD-25/routeOneMixerSourceToOneBus.ck||Route One Mixer Source To One Bus|MediaTimelineMixer / MediaMixerGroup|ARD-25/sumManyMixerSources.ck||Sum Many Mixer Sources|MediaTimelineMixer / MediaMixerGroup|ARD-25/fanOutMixerSource.ck||Fan Out Mixer Source|MediaTimelineMixer / MediaMixerGroup",
    "ARD-26|ARD-26/returnMixerAuxToMaster.ck||Return Mixer Aux To Master|MediaTimelineMixer / MediaMixerGroup|ARD-26/routeParallelMixerPaths.ck||Route Parallel Mixer Paths|MediaTimelineMixer / MediaMixerGroup|ARD-26/sendMixerSignalPreFader.ck||Send Mixer Signal Pre Fader|MediaTimelineMixer / MediaMixerGroup",
    "ARD-27|ARD-27/muteMixerGroup.ck||Mute Mixer Group|MediaTimelineMixer / MediaMixerGroup|ARD-27/changeMixerGroupGain.ck||Change Mixer Group Gain|MediaTimelineMixer / MediaMixerGroup|ARD-27/soloMixerGroup.ck||Solo Mixer Group|MediaTimelineMixer / MediaMixerGroup",
    "ARD-28|ARD-28/multiplyMixerFaderByVca.ck||Multiply Mixer Fader By Vca|MediaTimelineMixer / MediaMixerGroup",
    "ARD-29|ARD-29/panMonoMixerTrack.ck||Pan Mono Mixer Track|MediaTimelineMixer / MediaMixerGroup|ARD-29/setMixerStereoWidth.ck||Set Mixer Stereo Width|MediaTimelineMixer / MediaMixerGroup|ARD-29/balanceStereoMixerTrack.ck||Balance Stereo Mixer Track|MediaTimelineMixer / MediaMixerGroup",
    "ARD-30|ARD-30/buildIndependentMixerOutputs.ck||Build Independent Mixer Outputs|MediaTimelineMixer / MediaMixerGroup|ARD-30/buildPreFaderFoldbackMix.ck||Build Pre Fader Foldback Mix|MediaTimelineMixer / MediaMixerGroup|ARD-30/listenToMixerAfterFader.ck||Listen To Mixer After Fader|MediaTimelineMixer / MediaMixerGroup",
    "ARD-31|ARD-31/insertMixerAutomationPoints.ck||Insert Mixer Automation Points|MediaTimelineMixer / MediaMixerGroup|ARD-31/reorderMixerAutomationPoints.ck||Reorder Mixer Automation Points|MediaTimelineMixer / MediaMixerGroup|ARD-31/editMixerAutomationValue.ck||Edit Mixer Automation Value|MediaTimelineMixer / MediaMixerGroup",
    "ARD-32|ARD-32/stepAutomationValues.ck||Step Automation Values|MediaAutomationLane|ARD-32/interpolateAutomationContinuously.ck||Interpolate Automation Continuously|MediaAutomationLane|ARD-32/mapAutomationSessionTime.ck||Map Automation Session Time|MediaAutomationLane",
    "ARD-33|ARD-33/writeAutomationLaneKey.ck||Write Automation Lane Key|MediaAutomationLane|ARD-33/readAutomationLane.ck||Read Automation Lane|MediaAutomationLane|ARD-33/replaceAutomationLaneKey.ck||Replace Automation Lane Key|MediaAutomationLane",
    "ARD-34|ARD-34/automateMixerMute.ck||Automate Mixer Mute|MediaAutomationLane / MediaTimelineMixer|ARD-34/automateMixerGain.ck||Automate Mixer Gain|MediaAutomationLane / MediaTimelineMixer|ARD-34/automateMixerPan.ck||Automate Mixer Pan|MediaAutomationLane / MediaTimelineMixer",
    "ARD-35|ARD-35/automateMidiProgramChange.ck||Automate Midi Program Change|MediaAutomationLane|ARD-35/automateMidiController.ck||Automate Midi Controller|MediaAutomationLane|ARD-35/automateMidiAftertouch.ck||Automate Midi Aftertouch|MediaAutomationLane",
    "ARD-36|ARD-36/captureMixerScene.ck||Capture Mixer Scene|MediaAutomationLane / MediaTimelineMixer|ARD-36/recallMixerScene.ck||Recall Mixer Scene|MediaAutomationLane / MediaTimelineMixer",
    "ARD-37|ARD-37/moveMidiNoteOnset.ck||Move Midi Note Onset|MidiFileIO|ARD-37/resizeMidiNoteDuration.ck||Resize Midi Note Duration|MidiFileIO|ARD-37/editMidiNoteVelocity.ck||Edit Midi Note Velocity|MidiFileIO",
    "ARD-38|ARD-38/removeMidiTrackEvent.ck||Remove Midi Track Event|MidiFileIO|ARD-38/duplicateMidiTrackEvent.ck||Duplicate Midi Track Event|MidiFileIO|ARD-38/insertMidiTrackEvent.ck||Insert Midi Track Event|MidiFileIO",
    "ARD-39|ARD-39/quantizeMidiNoteGrid.ck||Quantize Midi Note Grid|MidiFileIO|ARD-39/applyMidiQuantizeSwing.ck||Apply Midi Quantize Swing|MidiFileIO|ARD-39/quantizeMidiWithPartialStrength.ck||Quantize Midi With Partial Strength|MidiFileIO",
    "ARD-40|ARD-40/transposeMidiByOctave.ck||Transpose Midi By Octave|MidiFileIO|ARD-40/transposeMidiBySemitones.ck||Transpose Midi By Semitones|MidiFileIO|ARD-40/transposeSelectedMidiNotes.ck||Transpose Selected Midi Notes|MidiFileIO",
    "ARD-41|ARD-41/overlapMidiArticulation.ck||Overlap Midi Articulation|MidiFileIO|ARD-41/joinMidiArticulationLegato.ck||Join Midi Articulation Legato|MidiFileIO|ARD-41/splitMidiNoteAtTick.ck||Split Midi Note At Tick|MidiFileIO",
    "ARD-42|ARD-42/insertMidiChord.ck||Insert Midi Chord|MediaMidiScale / MidiFileIO|ARD-42/buildMidiChordFromScale.ck||Build Midi Chord From Scale|MediaMidiScale / MidiFileIO|ARD-42/editMidiChordAsGroup.ck||Edit Midi Chord As Group|MediaMidiScale / MidiFileIO",
    "ARD-43|ARD-43/resizeMidiNoteGroup.ck||Resize Midi Note Group|MidiFileIO|ARD-43/shiftMidiNoteGroup.ck||Shift Midi Note Group|MidiFileIO|ARD-43/changeMidiGroupVelocity.ck||Change Midi Group Velocity|MidiFileIO",
    "ARD-44|ARD-44/tuneMidiQuarterTone.ck||Tune Midi Quarter Tone|MediaMidiScale|ARD-44/convertMidiTuningFrequency.ck||Convert Midi Tuning Frequency|MediaMidiScale|ARD-44/chooseMidiScaleNotes.ck||Choose Midi Scale Notes|MediaMidiScale",
    "ARD-45|ARD-45/selectMidiInstrumentProgram.ck||Select Midi Instrument Program|MidiFileIO|ARD-45/selectMidiInstrumentBank.ck||Select Midi Instrument Bank|MidiFileIO",
    "ARD-46|ARD-46/duplicateLinkedMidiRegion.ck||Duplicate Linked Midi Region|MediaTimelineSession|ARD-46/duplicateIndependentMidiRegion.ck||Duplicate Independent Midi Region|MediaTimelineSession|ARD-46/isolateMidiChannelFromRegion.ck||Isolate Midi Channel From Region|MediaTimelineSession",
    "ARD-47|ARD-47/setMidiInitialTempo.ck||Set Midi Initial Tempo|MediaMusicalTime / MidiFileIO|ARD-47/changeMidiTempoAtTick.ck||Change Midi Tempo At Tick|MediaMusicalTime / MidiFileIO|ARD-47/rampMidiTempoOverTicks.ck||Ramp Midi Tempo Over Ticks|MediaMusicalTime / MidiFileIO",
    "ARD-48|ARD-48/setMidiTimeSignature.ck||Set Midi Time Signature|MediaMusicalTime / MidiFileIO|ARD-48/readMidiMeterChanges.ck||Read Midi Meter Changes|MediaMusicalTime / MidiFileIO|ARD-48/resolveMidiFractionalBeat.ck||Resolve Midi Fractional Beat|MediaMusicalTime / MidiFileIO",
    "ARD-49|ARD-49/mapMidiTicksToSamples.ck||Map Midi Ticks To Samples|MediaMusicalTime / MidiFileIO|ARD-49/mapVideoFramesToMidiTicks.ck||Map Video Frames To Midi Ticks|MediaMusicalTime / MidiFileIO|ARD-49/mapMidiTicksToBeats.ck||Map Midi Ticks To Beats|MediaMusicalTime / MidiFileIO",
    "ARD-50|ARD-50/anchorMediaToAbsoluteSeconds.ck||Anchor Media To Absolute Seconds|MediaMusicalTime / MidiFileIO|ARD-50/anchorMediaToMusicalTicks.ck||Anchor Media To Musical Ticks|MediaMusicalTime / MidiFileIO",
    "ARD-51|ARD-51/accentMediaMetronomeDownbeat.ck||Accent Media Metronome Downbeat|MediaMusicalTime / MidiFileIO|ARD-51/configureMediaMetronome.ck||Configure Media Metronome|MediaMusicalTime / MidiFileIO|ARD-51/subdivideMediaMetronomeBeats.ck||Subdivide Media Metronome Beats|MediaMusicalTime / MidiFileIO",
    "ARD-52|ARD-52/encodeMediaMachineCommand.ck||Encode Media Machine Command|MediaTimecode / MediaClipLauncher|ARD-52/decodeMediaMidiTimecode.ck||Decode Media Midi Timecode|MediaTimecode / MediaClipLauncher|ARD-52/roundTripMediaLtc.ck||Round Trip Media Ltc|MediaTimecode / MediaClipLauncher",
    "ARD-53|ARD-53/alignMediaSignalPaths.ck||Align Media Signal Paths|AudioWaveRecording / AudioPathAlignment|ARD-53/compensateRecordedMediaOffset.ck||Compensate Recorded Media Offset|AudioWaveRecording / AudioPathAlignment",
    "ARD-54|ARD-54/bindReusableMidiClipCue.ck||Bind Reusable Midi Clip Cue|MediaClipLauncher|ARD-54/bindReusableAudioClipCue.ck||Bind Reusable Audio Clip Cue|MediaClipLauncher",
    "ARD-55|ARD-55/launchSingleMediaClip.ck||Launch Single Media Clip|MediaClipLauncher|ARD-55/launchSynchronizedMediaScene.ck||Launch Synchronized Media Scene|MediaClipLauncher",
    "ARD-56|ARD-56/launchClipOnNextBar.ck||Launch Clip On Next Bar|MediaClipLauncher|ARD-56/launchClipOnNextBeat.ck||Launch Clip On Next Beat|MediaClipLauncher|ARD-56/launchClipOnBeatSubdivision.ck||Launch Clip On Beat Subdivision|MediaClipLauncher",
    "ARD-57|ARD-57/stopMediaClipFollow.ck||Stop Media Clip Follow|MediaClipLauncher|ARD-57/chooseWeightedMediaClipFollow.ck||Choose Weighted Media Clip Follow|MediaClipLauncher|ARD-57/repeatLaunchedMediaCues.ck||Repeat Launched Media Cues|MediaClipLauncher",
    "ARD-58|ARD-58/fitMediaCueToMusicalTime.ck||Fit Media Cue To Musical Time|MediaClipLauncher|ARD-58/placeMediaSceneIntoLinearPlaylists.ck||Place Media Scene Into Linear Playlists|MediaClipLauncher|ARD-58/preservePitchWhenFittingMediaCue.ck||Preserve Pitch When Fitting Media Cue|MediaClipLauncher",
    "ARD-59|ARD-59/measureAudioSamplePeak.ck||Measure Audio Sample Peak|AudioWaveMeter / AudioWaveLevels|ARD-59/measureAudioRmsLevel.ck||Measure Audio Rms Level|AudioWaveMeter / AudioWaveLevels|ARD-59/readAudioPpmMeter.ck||Read Audio Ppm Meter|AudioWaveMeter / AudioWaveLevels",
    "ARD-60|ARD-60/measureIntegratedAudioLoudness.ck||Measure Integrated Audio Loudness|AudioWaveLevels|ARD-60/measureAudioLoudnessRange.ck||Measure Audio Loudness Range|AudioWaveLevels|ARD-60/measureShortTermAudioLoudness.ck||Measure Short Term Audio Loudness|AudioWaveLevels",
    "ARD-61|ARD-61/analyzeMediaAudioFft.ck||Analyze Media Audio Fft|AudioWaveMeter / AudioWaveLevels|ARD-61/exportMediaAudioSpectrogram.ck||Export Media Audio Spectrogram|AudioWaveMeter / AudioWaveLevels|ARD-61/compareMediaAudioSignals.ck||Compare Media Audio Signals|AudioWaveMeter / AudioWaveLevels",
    "ARD-62|ARD-62/findMediaAudioAttacks.ck||Find Media Audio Attacks|AudioWaveAudit|ARD-62/segmentMediaAudioRhythm.ck||Segment Media Audio Rhythm|AudioWaveAudit",
    "ARD-63|ARD-63/normalizeMediaSamplePeak.ck||Normalize Media Sample Peak|AudioWaveMastering|ARD-63/normalizeMediaTruePeak.ck||Normalize Media True Peak|AudioWaveMastering|ARD-63/normalizeMediaIntegratedLoudness.ck||Normalize Media Integrated Loudness|AudioWaveMastering",
    "ARD-64|ARD-64/auditMediaAudioStatistics.ck||Audit Media Audio Statistics|AudioWaveAudit",
    "ARD-65|ARD-65/bindVideoToMediaSession.ck|$source.mkv|Bind Video To Media Session|MediaTimelineVideo / AudioWaveAudit",
    "ARD-66|ARD-66/extractMediaVideoAudio.ck|$source.mkv:%result.wav|Extract Media Video Audio|MediaTimelineVideo / AudioWaveAudit",
    "ARD-67|ARD-67/renderMidiAtVideoSessionTempo.ck||Render Midi At Video Session Tempo|MediaTimelineVideo / AudioWaveAudit",
    "ARD-68|ARD-68/overlayMediaVideoSoundtracks.ck|$source.mkv:%result.mkv|Overlay Media Video Soundtracks|MediaTimelineVideo / AudioWaveAudit",
    "ARD-69|ARD-69/muxMediaTimelineFinalSoundtrack.ck|$source.mkv:$source.wav:%result.mkv|Mux Media Timeline Final Soundtrack|MediaTimelineVideo / AudioWaveAudit",
    "ARD-70|ARD-70/mixMediaTimelineOffline.ck||Mix Media Timeline Offline|MediaTimelineVideo / AudioWaveAudit|ARD-70/playMediaTimelineInRealTime.ck||Play Media Timeline In Real Time|MediaTimelineVideo / AudioWaveAudit",
    "ARD-71|ARD-71/captureMediaBusStem.ck||Capture Media Bus Stem|MediaTimelineStems|ARD-71/captureMediaGroupStem.ck||Capture Media Group Stem|MediaTimelineStems|ARD-71/captureMediaTrackStem.ck||Capture Media Track Stem|MediaTimelineStems",
    "ARD-72|ARD-72/ditherTimelineAudioExport.ck|%result.wav|Dither Timeline Audio Export|AudioIO",
    "ARD-73|ARD-73/exportTimelineRegion.ck|%result.wav|Export Timeline Region|MediaTimelineExchange",
    "ARD-74|ARD-74/importTimelineAudioAndMidi.ck|$source.wav:$source.mid|Import Timeline Audio And Midi|MediaTimelineExchange",
    "ARD-76|ARD-76/editMediaSessionProgrammatically.ck||Edit Media Session Programmatically|MediaTimelineControl|ARD-76/notifyScheduledMediaSessionEdit.ck||Notify Scheduled Media Session Edit|MediaTimelineControl|ARD-76/applyAtomicMediaSessionBatch.ck||Apply Atomic Media Session Batch|MediaTimelineControl",
    "AUD-01|AUD-01/createAudioWaveProject.ck||Create Audio Wave Project|AudioWaveProject|AUD-01/duplicateAudioWaveProject.ck||Duplicate Audio Wave Project|AudioWaveProject",
    "AUD-02|AUD-02/addMonoWaveTrack.ck||Add Mono Wave Track|AudioWaveProject|AUD-02/addStereoWaveTrack.ck||Add Stereo Wave Track|AudioWaveProject|AUD-02/addMultipleWaveTracks.ck||Add Multiple Wave Tracks|AudioWaveProject",
    "AUD-03|AUD-03/nameWaveClip.ck||Name Wave Clip|AudioWaveProject|AUD-03/positionWaveClip.ck||Position Wave Clip|AudioWaveProject|AUD-03/measureWaveClipDuration.ck||Measure Wave Clip Duration|AudioWaveProject",
    "AUD-04|AUD-04/accessWaveSample.ck||Access Wave Sample|AudioWaveEdit / AudioWaveSamples|AUD-04/writeWaveSample.ck||Write Wave Sample|AudioWaveEdit / AudioWaveSamples|AUD-04/replaceWaveSamples.ck||Replace Wave Samples|AudioWaveEdit / AudioWaveSamples",
    "AUD-05|AUD-05/convertWaveStereoToMono.ck||Convert Wave Stereo To Mono|AudioWaveChannels|AUD-05/reverseWaveChannelOrder.ck||Reverse Wave Channel Order|AudioWaveChannels|AUD-05/convertWaveMonoToStereo.ck||Convert Wave Mono To Stereo|AudioWaveChannels",
    "AUD-06|AUD-06/selectWaveTimeInterval.ck||Select Wave Time Interval|AudioWaveProject / AudioWaveSamples|AUD-06/selectWaveFrequencyBins.ck||Select Wave Frequency Bins|AudioWaveProject / AudioWaveSamples|AUD-06/selectWaveTrackGroup.ck||Select Wave Track Group|AudioWaveProject / AudioWaveSamples",
    "AUD-07|AUD-07/insertWaveSamples.ck||Insert Wave Samples|AudioWaveEdit|AUD-07/duplicateWaveSamples.ck||Duplicate Wave Samples|AudioWaveEdit|AUD-07/deleteWaveSamples.ck||Delete Wave Samples|AudioWaveEdit",
    "AUD-08|AUD-08/appendWaveSamplesAsContinuation.ck||Append Wave Samples As Continuation|AudioWaveProject|AUD-08/extractIndependentWaveInterval.ck||Extract Independent Wave Interval|AudioWaveProject|AUD-08/splitWaveClip.ck||Split Wave Clip|AudioWaveProject",
    "AUD-09|AUD-09/insertWaveSilence.ck||Insert Wave Silence|AudioWaveEdit|AUD-09/replaceWaveWithSilence.ck||Replace Wave With Silence|AudioWaveEdit|AUD-09/removeWaveSilence.ck||Remove Wave Silence|AudioWaveEdit",
    "AUD-10|AUD-10/moveWaveClipInTime.ck||Move Wave Clip In Time|AudioWaveProject|AUD-10/alignWaveClipsRelatively.ck||Align Wave Clips Relatively|AudioWaveProject|AUD-10/distributeWaveClipsWithGap.ck||Distribute Wave Clips With Gap|AudioWaveProject",
    "AUD-11|AUD-11/sumWaveTracks.ck||Sum Wave Tracks|AudioWaveMix|AUD-11/mixWaveProjectToMono.ck||Mix Wave Project To Mono|AudioWaveMix|AUD-11/renderWaveMixToBuffer.ck||Render Wave Mix To Buffer|AudioWaveMix",
    "AUD-12|AUD-12/interpolateWaveEnvelope.ck||Interpolate Wave Envelope|AudioWaveMix|AUD-12/addWaveEnvelopeControlPoints.ck||Add Wave Envelope Control Points|AudioWaveMix|AUD-12/applyWaveAmplitudeEnvelope.ck||Apply Wave Amplitude Envelope|AudioWaveMix",
    "AUD-13|AUD-13/generateWaveSine.ck||Generate Wave Sine|AudioWaveGenerator|AUD-13/generateWaveSquare.ck||Generate Wave Square|AudioWaveGenerator|AUD-13/generateWaveSawtooth.ck||Generate Wave Sawtooth|AudioWaveGenerator",
    "AUD-14|AUD-14/generateWavePinkNoise.ck||Generate Wave Pink Noise|AudioWaveGenerator|AUD-14/generateWaveBrownNoise.ck||Generate Wave Brown Noise|AudioWaveGenerator|AUD-14/generateWaveWhiteNoise.ck||Generate Wave White Noise|AudioWaveGenerator",
    "AUD-15|AUD-15/sweepWaveFrequency.ck||Sweep Wave Frequency|AudioWaveGenerator|AUD-15/generateLinearWaveSweep.ck||Generate Linear Wave Sweep|AudioWaveGenerator|AUD-15/generateLogWaveSweep.ck||Generate Log Wave Sweep|AudioWaveGenerator",
    "AUD-16|AUD-16/generateWaveSilence.ck||Generate Wave Silence|AudioWaveGenerator|AUD-16/renderWaveRhythmPattern.ck||Render Wave Rhythm Pattern|AudioWaveGenerator|AUD-16/renderWaveClickTrack.ck||Render Wave Click Track|AudioWaveGenerator",
    "AUD-17|AUD-17/synthesizeWaveDrum.ck||Synthesize Wave Drum|AudioWaveGenerator|AUD-17/synthesizeWavePluckedString.ck||Synthesize Wave Plucked String|AudioWaveGenerator|AUD-17/implementCustomWaveGenerator.ck||Implement Custom Wave Generator|AudioWaveGenerator",
    "AUD-18|AUD-18/invertWavePolarity.ck||Invert Wave Polarity|AudioWaveLevels|AUD-18/applyLinearWaveGain.ck||Apply Linear Wave Gain|AudioWaveLevels|AUD-18/applyWaveGainInDecibels.ck||Apply Wave Gain In Decibels|AudioWaveLevels",
    "AUD-19|AUD-19/normalizeWavePeak.ck||Normalize Wave Peak|AudioWaveLevels|AUD-19/removeWaveDcOffset.ck||Remove Wave Dc Offset|AudioWaveLevels|AUD-19/normalizeWaveChannelsIndependently.ck||Normalize Wave Channels Independently|AudioWaveLevels",
    "AUD-20|AUD-20/measureWaveRms.ck||Measure Wave Rms|AudioWaveLevels / AudioWaveGenerator|AUD-20/measureWaveIntegratedLoudness.ck||Measure Wave Integrated Loudness|AudioWaveLevels / AudioWaveGenerator|AUD-20/normalizeWavePerceivedLoudness.ck||Normalize Wave Perceived Loudness|AudioWaveLevels / AudioWaveGenerator",
    "AUD-21|AUD-21/setWaveCompressorRatio.ck||Set Wave Compressor Ratio|AudioWaveDynamics|AUD-21/softenWaveCompressorKnee.ck||Soften Wave Compressor Knee|AudioWaveDynamics|AUD-21/setWaveCompressorRelease.ck||Set Wave Compressor Release|AudioWaveDynamics",
    "AUD-22|AUD-22/limitWavePeaks.ck||Limit Wave Peaks|AudioWaveDynamics|AUD-22/setWaveLimiterCeiling.ck||Set Wave Limiter Ceiling|AudioWaveDynamics|AUD-22/setWaveLimiterRelease.ck||Set Wave Limiter Release|AudioWaveDynamics",
    "AUD-23|AUD-23/gateWaveNoise.ck||Gate Wave Noise|AudioWaveDynamics|AUD-23/duckWaveUnderSidechain.ck||Duck Wave Under Sidechain|AudioWaveDynamics|AUD-23/chooseWaveDuckingControl.ck||Choose Wave Ducking Control|AudioWaveDynamics",
    "AUD-24|AUD-24/lowPassWave.ck||Low Pass Wave|AudioWaveEqualizer / AudioWaveGenerator|AUD-24/highPassWave.ck||High Pass Wave|AudioWaveEqualizer / AudioWaveGenerator|AUD-24/bandPassWave.ck||Band Pass Wave|AudioWaveEqualizer / AudioWaveGenerator",
    "AUD-25|AUD-25/filterWaveButterworth.ck||Filter Wave Butterworth|AudioWaveEqualizer / AudioWaveGenerator|AUD-25/chooseWaveFilterOrder.ck||Choose Wave Filter Order|AudioWaveEqualizer / AudioWaveGenerator|AUD-25/filterWaveChebyshevOne.ck||Filter Wave Chebyshev One|AudioWaveEqualizer / AudioWaveGenerator",
    "AUD-26|AUD-26/setWaveGraphicEqGain.ck||Set Wave Graphic Eq Gain|AudioWaveEqualizer / AudioWaveGenerator|AUD-26/chooseWaveEqBands.ck||Choose Wave Eq Bands|AudioWaveEqualizer / AudioWaveGenerator|AUD-26/interpolateWaveGraphicEqCurve.ck||Interpolate Wave Graphic Eq Curve|AudioWaveEqualizer / AudioWaveGenerator",
    "AUD-27|AUD-27/applyWaveShelvingEq.ck||Apply Wave Shelving Eq|AudioWaveEqualizer / AudioWaveGenerator|AUD-27/narrowWaveParametricQ.ck||Narrow Wave Parametric Q|AudioWaveEqualizer / AudioWaveGenerator|AUD-27/cutWaveParametricGain.ck||Cut Wave Parametric Gain|AudioWaveEqualizer / AudioWaveGenerator",
    "AUD-28|AUD-28/applyArbitraryWaveResponse.ck||Apply Arbitrary Wave Response|AudioWaveEqualizer / AudioWaveGenerator",
    "AUD-29|AUD-29/learnWaveNoiseProfile.ck||Learn Wave Noise Profile|AudioWaveGenerator|AUD-29/reduceWaveProfiledNoise.ck||Reduce Wave Profiled Noise|AudioWaveGenerator|AUD-29/smoothWaveNoiseReduction.ck||Smooth Wave Noise Reduction|AudioWaveGenerator",
    "AUD-30|AUD-30/removeWaveCrackle.ck||Remove Wave Crackle|AudioWaveRepair|AUD-30/repairWaveDiscontinuity.ck||Repair Wave Discontinuity|AudioWaveRepair|AUD-30/removeWaveClick.ck||Remove Wave Click|AudioWaveRepair",
    "AUD-31|AUD-31/reconstructMissingWaveSamples.ck||Reconstruct Missing Wave Samples|AudioWaveRepair",
    "AUD-33|AUD-33/notchWaveFrequency.ck||Notch Wave Frequency|AudioWaveRestoration / AudioWaveGenerator|AUD-33/removeWaveMainsHum.ck||Remove Wave Mains Hum|AudioWaveRestoration / AudioWaveGenerator|AUD-33/suppressUnwantedWaveHarmonics.ck||Suppress Unwanted Wave Harmonics|AudioWaveRestoration / AudioWaveGenerator",
    "AUD-34|AUD-34/attenuateWaveSibilance.ck||Attenuate Wave Sibilance|AudioWaveRestoration / AudioWaveGenerator",
    "AUD-35|AUD-35/transposeWaveAtFixedDuration.ck||Transpose Wave At Fixed Duration|AudioWaveGenerator",
    "AUD-36|AUD-36/stretchWaveAtFixedPitch.ck||Stretch Wave At Fixed Pitch|AudioWaveGenerator",
    "AUD-37|AUD-37/changeWaveSpeedAndPitch.ck||Change Wave Speed And Pitch|AudioWaveGenerator",
    "AUD-38|AUD-38/rampWaveTempo.ck||Ramp Wave Tempo|AudioWaveGenerator|AUD-38/rampWavePitch.ck||Ramp Wave Pitch|AudioWaveGenerator",
    "AUD-39|AUD-39/resampleWaveBuffer.ck||Resample Wave Buffer|AudioWaveTime|AUD-39/repeatWaveBuffer.ck||Repeat Wave Buffer|AudioWaveTime|AUD-39/convertWaveSampleRate.ck||Convert Wave Sample Rate|AudioWaveTime",
    "AUD-40|AUD-40/shapeWaveFadeCurve.ck||Shape Wave Fade Curve|AudioWaveTime|AUD-40/fadeWaveIn.ck||Fade Wave In|AudioWaveTime|AUD-40/fadeWaveOut.ck||Fade Wave Out|AudioWaveTime",
    "AUD-41|AUD-41/overlapWaveClips.ck||Overlap Wave Clips|AudioWaveCrossfade|AUD-41/overlapWaveTracks.ck||Overlap Wave Tracks|AudioWaveCrossfade|AUD-41/useComplementaryWaveCrossfadeGains.ck||Use Complementary Wave Crossfade Gains|AudioWaveCrossfade",
    "AUD-42|AUD-42/echoWaveImpulse.ck||Echo Wave Impulse|AudioWaveEffects|AUD-42/feedBackWaveDelay.ck||Feed Back Wave Delay|AudioWaveEffects|AUD-42/applyMultipleWaveDelayTaps.ck||Apply Multiple Wave Delay Taps|AudioWaveEffects",
    "AUD-43|AUD-43/renderWaveReverb.ck||Render wave reverb|AudioWaveEffects|AUD-43/mixDryAndWetWaveReverb.ck||Mix dry and wet wave reverb|AudioWaveEffects|AUD-43/setWaveReverbPreDelay.ck||Set wave reverb pre delay|AudioWaveEffects",
    "AUD-44|AUD-44/clipWavePeaks.ck||Clip wave peaks|AudioWaveEffects|AUD-44/saturateWaveSoftly.ck||Saturate wave softly|AudioWaveEffects|AUD-44/shapeWaveWithCubicCurve.ck||Shape wave with cubic curve|AudioWaveEffects",
    "AUD-45|AUD-45/applyWaveTremolo.ck||Apply wave tremolo|AudioWaveEffects|AUD-45/applyWaveWah.ck||Apply wave wah|AudioWaveEffects / AudioWaveGenerator|AUD-45/applyWavePhaser.ck||Apply wave phaser|AudioWaveEffects / AudioWaveGenerator",
    "AUD-46|AUD-46/measureWaveMean.ck||Measure wave mean|AudioWaveAnalysis|AUD-46/measureWaveMaximum.ck||Measure wave maximum|AudioWaveAnalysis|AUD-46/measureWaveMinimum.ck||Measure wave minimum|AudioWaveAnalysis",
    "AUD-47|AUD-47/computeWaveRealCepstrum.ck||Compute wave real cepstrum|AudioWaveGenerator|AUD-47/measureWaveSpectrumPower.ck||Measure wave spectrum power|AudioWaveGenerator|AUD-47/measureWaveSpectrumAmplitude.ck||Measure wave spectrum amplitude|AudioWaveGenerator",
    "AUD-48|AUD-48/listWaveRhythmEvents.ck||List wave rhythm events|AudioWaveAnalysis / AudioWaveGenerator|AUD-48/detectWaveAttacks.ck||Detect wave attacks|AudioWaveAnalysis / AudioWaveGenerator|AUD-48/estimateWaveBeatGrid.ck||Estimate wave beat grid|AudioWaveAnalysis / AudioWaveGenerator",
    "AUD-49|AUD-49/segmentWaveByActivity.ck||Segment wave by activity|AudioWaveAnalysis / AudioWaveGenerator|AUD-49/findWaveActiveRegions.ck||Find wave active regions|AudioWaveAnalysis / AudioWaveGenerator|AUD-49/findWaveSilentRegions.ck||Find wave silent regions|AudioWaveAnalysis / AudioWaveGenerator",
    "AUD-50|AUD-50/measureWaveVoiceToNoiseContrast.ck||Measure wave voice to noise contrast|AudioWaveAnalysis",
    "AUD-51|AUD-51/exportWaveSamplesTsv.ck|%samples.tsv|Export wave samples tsv|AudioWaveExport",
    "AUD-52|AUD-52/mapWaveSpectrumOnLinearAxis.ck||Map wave spectrum on linear axis|AudioWaveSpectral / AudioWaveGenerator|AUD-52/mapWaveTimeAndFrequency.ck||Map wave time and frequency|AudioWaveSpectral / AudioWaveGenerator|AUD-52/mapWaveSpectrumOnLogAxis.ck||Map wave spectrum on log axis|AudioWaveSpectral / AudioWaveGenerator",
    "AUD-53|AUD-53/editWaveTimeFrequencyRectangle.ck||Edit wave time frequency rectangle|AudioWaveSpectral / AudioWaveGenerator",
    "AUD-54|AUD-54/deleteWaveSpectralRegion.ck||Delete wave spectral region|AudioWaveSpectral / AudioWaveGenerator|AUD-54/amplifyWaveSpectralRegion.ck||Amplify wave spectral region|AudioWaveSpectral / AudioWaveGenerator|AUD-54/attenuateWaveSpectralRegion.ck||Attenuate wave spectral region|AudioWaveSpectral / AudioWaveGenerator",
    "AUD-55|AUD-55/resynthesizeAudio.ck||Resynthesize audio|AudioWaveSpectral / AudioWaveGenerator|AUD-55/changeSpectralOverlap.ck||Change spectral overlap|AudioWaveSpectral / AudioWaveGenerator|AUD-55/chooseWaveResynthesisWindow.ck||Choose wave resynthesis window|AudioWaveSpectral / AudioWaveGenerator",
    "AUD-56|AUD-56/captureMono.ck||Capture mono|AudioWaveRecording|AUD-56/captureStereo.ck||Capture stereo|AudioWaveRecording|AUD-56/selectCaptureSource.ck||Select capture source|AudioWaveRecording",
    "AUD-57|AUD-57/setCaptureDuration.ck||Set capture duration|AudioWaveRecording|AUD-57/scheduleAudioCapture.ck||Schedule audio capture|AudioWaveRecording|AUD-57/triggerAudioCapture.ck||Trigger audio capture|AudioWaveRecording",
    "AUD-58|AUD-58/playAudioInterval.ck||Play audio interval|AudioWavePlayback|AUD-58/soloAudioChannel.ck||Solo audio channel|AudioWavePlayback|AUD-58/loopWavePlayback.ck||Loop wave playback|AudioWavePlayback / AudioWaveRecording",
    "AUD-59|AUD-59/measureAudioLatency.ck||Measure audio latency|AudioWaveRecording|AUD-59/overdubAudioBuffer.ck||Overdub audio buffer|AudioWaveRecording|AUD-59/alignAudioOverdub.ck||Align audio overdub|AudioWaveRecording",
    "AUD-60|AUD-60/roundTripWav.ck|%result.wav|Round Trip Wav|AudioIO",
    "AUD-61|AUD-61/roundTripFlac.ck|%result.flac|Round Trip Flac|AudioIO",
    "AUD-62|AUD-62/tagWavTitle.ck|%result.wav|Tag Wav Title|AudioIO",
    "AUD-63|AUD-63/export24BitPcm.ck|%result.wav|Export24Bit Pcm|AudioIO",
    "AUD-64|AUD-64/chainAudioEffects.ck||Chain audio effects|AudioWaveChain / AudioWaveEffects|AUD-64/bypassAudioEffect.ck||Bypass audio effect|AudioWaveChain / AudioWaveEffects|AUD-64/reuseAudioEffect.ck||Reuse audio effect|AudioWaveChain / AudioWaveEffects",
    "AUD-67|AUD-67/recoverWaveFromBackup.ck|%result.wav|Recover wave from backup|AudioIO"
] @=> string families[];


"examples/TheGreatProject/" => string exampleRoot;
"build/multimedia-windows/install/chugins" => string nativePlugins;
"build/chugl-bld-backend" => string renderPlugins;
"ffmpeg -nostdin -hide_banner -loglevel error " => string ffmpeg;
60 => int framesPerScene;
2.5::second => dur sceneDuration;

fun string field(string row, int slot) {
    0 => int first;
    for (0 => int i; i < slot; i++) {
        row.find("|", first) => int divider;
        if (divider < 0) return "";
        divider + 1 => first;
    }
    row.find("|", first) => int last;
    if (last < 0) return row.substring(first);
    return row.substring(first, last - first);
}

fun void require(int ok, string action) {
    if (!ok) {
        cherr <= "Showreel: " <= action <= IO.newline();
        me.exit();
    }
}

fun int exists(string path) {
    FileIO file;
    if (!file.open(path, FileIO.READ)) return 0;
    file.close();
    return 1;
}

fun void writeText(string path, string content) {
    FileIO file;
    require(file.open(path, FileIO.WRITE), "could not write " + path);
    file <= content;
    file.close();
}

fun void run(string command, string action) {
    require(Std.system(command) == 0, action);
}

fun void generateFixtureMidi(string path) {
    // One SMF track at 480 ticks per quarter note, one note and an end marker.
    [0x4d,0x54,0x68,0x64,0,0,0,6,0,0,0,1,1,0xe0,
     0x4d,0x54,0x72,0x6b,0,0,0,13,
     0,0x90,60,90,0x83,0x60,0x80,60,0,0,0xff,0x2f,0] @=> int bytes[];
    FileIO midi;
    require(midi.open(path, FileIO.WRITE | FileIO.BINARY), "could not create fixture MIDI");
    for (0 => int i; i < bytes.size(); i++) midi.write(bytes[i], IO.INT8);
    midi.close();
}

fun void generateFixtures(string dir) {
    run(ffmpeg + "-y -f lavfi -i sine=frequency=330:sample_rate=8000:duration=1 "
        + "-c:a pcm_s16le " + dir + "/source.wav", "could not synthesize fixture WAV");
    run(ffmpeg + "-y -i " + dir + "/source.wav -map 0:a -c:a copy " + dir + "/copy.wav",
        "could not copy the waveform fixture");
    run(ffmpeg + "-y -f lavfi -i testsrc2=s=160x96:r=24:d=1 "
        + "-i " + dir + "/source.wav -map 0:v -map 1:a -c:v ffv1 -c:a pcm_s16le "
        + dir + "/source.mkv", "could not generate fixture video");
    run(ffmpeg + "-y -f lavfi -i testsrc2=s=96x64:r=1 -frames:v 1 "
        + "-threads 1 -pix_fmt rgb24 -update 1 " + dir + "/source.tiff",
        "could not generate fixture TIFF");
    run(ffmpeg + "-y -i " + dir + "/source.wav -c:a aac -metadata title=\"Session Title\" "
        + dir + "/source.m4a", "could not generate tagged audio");
    run("ffprobe -v error -show_format -of json " + dir + "/source.m4a > " + dir + "/metadata.json",
        "could not inspect the generated metadata");
    // The existing title example expects a single-line report.
    FileIO report;
    require(report.open(dir + "/metadata.json", FileIO.READ), "could not read metadata");
    "" => string json;
    while (report.more()) report.readLine().trim() +=> json;
    report.close();
    writeText(dir + "/report.json", json);
    writeText(dir + "/progress.curve", "0 0 linear\n2 1 linear\n");
    writeText(dir + "/captions.srt", "1\n00:00:00,000 --> 00:00:00,900\nMade with ChucK\n\n");
    generateFixtureMidi(dir + "/source.mid");
}

fun string[] readEvidence(string path) {
    FileIO file;
    ["", ""] @=> string report[];
    if (!file.open(path, FileIO.READ)) {
        "Could not read the child log." => report[0];
        return report;
    }
    while (file.more()) {
        file.readLine().trim() => string line;
        line.lower() => string lower;
        if (line.find("ERROR") == 0 || lower.find("error:") >= 0 ||
            lower.find("exception") >= 0 || lower.find("syntax error") >= 0 || lower.find("cannot open") >= 0 ||
            lower.find("cannot resolve") >= 0 || lower.find("undefined") >= 0 ||
            lower.find("no such file") >= 0) {
            line => report[0];
        } else if (line.length() && line.find("[chuck]") != 0 &&
                   line.find("[ChuGL]") != 0 && line.find("WARNING") != 0) {
            line => report[1];
        }
    }
    file.close();
    return report;
}

fun string shorten(string value, int width) {
    if (value.length() <= width) return value;
    return value.substring(0, width - 3) + "...";
}

fun string foldTitle(string title) {
    "" => string wrapped;
    for (0 => int line; line<5 && title.length(); line++) {
        if (line) "\n" +=> wrapped;
        if (line==4) return wrapped+shorten(title,19);
        if (title.length()<=19) return wrapped+title;
        19 => int split;
        while (split>0 && title.charAt(split)!=32) split--;
        if (!split) 19 => split;
        title.substring(0,split) +=> wrapped;
        title.substring(split).trim() => title;
    }
    return wrapped;
}

fun string drawText(string root, string name, int size, string color, string x, string y) {
    return "drawtext=fontfile=" + root + "/font.ttf:textfile=" + root + "/" + name
        + ".txt:expansion=none:fontsize=" + size + ":fontcolor=" + color + ":x=" + x + ":y=" + y;
}

fun string label(string id) {
    if (id.find("GLX") == 0) return "VECTOR GRAPHICS";
    if (id.find("GIM") == 0) return "RASTER GRAPHICS";
    if (id.find("BLD") == 0) return "3D MODELING";
    if (id.find("SCR") == 0) return "TYPE & PUBLICATION";
    if (id.find("KDN") == 0) return "VIDEO";
    if (id.find("ARD") == 0) return "SAMPLES & MIDI NOTES";
    return "AUDIO SHOWN SILENTLY";
}

fun string accent(string id) {
    if (id.find("GLX") == 0) return "0x67E8F9";
    if (id.find("GIM") == 0) return "0xF9A8D4";
    if (id.find("BLD") == 0) return "0xA5B4FC";
    if (id.find("SCR") == 0) return "0xFDE68A";
    if (id.find("KDN") == 0) return "0xC4B5FD";
    if (id.find("ARD") == 0) return "0x86EFAC";
    return "0xFDBA74";
}

fun string findArtifact(string prefix) {
    ["result.png","frame000000.png","result.tiff","result.gif","result.mkv","result.mp4",
     "result.wav","result.flac","result.svg","result.pdf","result.ckfolio","samples.tsv"]
        @=> string names[];
    for (0 => int i; i < names.size(); i++) if (exists(prefix + names[i])) return names[i];
    return "";
}

fun int previewArtifact(string input, string target, string color, string dir) {
    if (!input.length() || input.find(".pdf") >= 0 || input.find(".ckfolio") >= 0 ||
        input.find(".tsv") >= 0) return 0;
    "-an " => string view;
    if (input.find(".wav") >= 0 || input.find(".flac") >= 0) {
        "-filter_complex \"showwavespic=s=656x336:colors=" + color + "\" " => view;
    }
    return Std.system(ffmpeg + "-i " + input + " " + view
        + "-frames:v 1 -threads 1 -update 1 -y " + target + " 2> " + dir + "/preview.log") == 0;
}



fun void renderScene(string dir, string family, string title, string api,
                     string picture, string script, string measurement, int index, int total, string partPath) {
    accent(family) => string color;
    family.find("AUD-")==0 || family.find("ARD-")==0 => int audioGroup;
    writeText(dir + "/brand.txt", "CHUCK  /  THE GREAT PROJECT");
    writeText(dir + "/category.txt", label(family));
    writeText(dir + "/title.txt", foldTitle(title));
    writeText(dir + "/api.txt", shorten(api, 34));
    writeText(dir + "/evidence.txt",
        (picture.find(".ffconcat")>=0 || picture.find("-demo-")>=0) ? "CAPTURED PROCESS" :
        (picture.length() ? "MEDIA PREVIEW" : (measurement.length() ? "MEASURED RESULT" : "WORKFLOW DIAGRAM")));
    writeText(dir + "/number.txt", family + "  /  " + (index + 1) + " OF " + total);
    writeText(dir + "/motion.txt", audioGroup ? "|" : ">");
    "[0:v]drawgrid=w=32:h=32:t=1:c=white@0.07,"
    + "drawbox=x=44:y=46:w=1192:h=628:color=0x10213B@0.93:t=fill,"
    + "drawbox=x=44:y=46:w=8:h=628:color=" + color + ":t=fill,"
    + "drawbox=x=542:y=148:w=650:h=404:color=0x0B1528:t=fill,"
    + "drawbox=x=542:y=148:w=650:h=404:color=" + color + "@0.45:t=2,"
    + "drawbox=x=76:y=630:w=1115:h=3:color=white@0.12:t=fill,"
    + "drawbox=x=76:y=630:w=" + ((1115 * (index + 1)) / total)
    + ":h=3:color=" + color + ":t=fill,"
    + drawText(dir, "brand", 24, "0xD6E4FF", "76", "72") + ","
    + drawText(dir, "category", 24, color, "76", "157") + ","
    + drawText(dir, "title", 23, "white", "76", "222") + ":line_spacing=-14,"
    + drawText(dir, "api", 20, "0xB6C7E4", "76", "389") + ","
    + drawText(dir, "evidence", 16, "0xDAE6FF", "559", "522") + ","
    + drawText(dir, "number", 19, "0xB6C7E4", "76", "587")
    + ",trim=end_frame=1,loop=loop=59:size=1:start=0,setpts=N/(24*TB)" => string base;
    picture.find(".png")>=0 => int still;
    if (picture.length()) {
        (audioGroup && measurement.length() ? "304" : "330")=>string proofHeight;
        "[plate];[1:v]fps=24,scale=624:"+proofHeight+":force_original_aspect_ratio=decrease,"
        + "pad=624:"+proofHeight+":(ow-iw)/2:(oh-ih)/2:color=0x0B1528,setsar=1[proof];"
        + "[plate][proof]overlay=x=555:y=164:eof_action=repeat" +=> base;
        if (still && !audioGroup) ":enable='gte(t,1.15)'" +=> base;
    }
    if (audioGroup && picture.length()) {
        if (measurement.length()) {
            measurement.replace("\"", "");
            writeText(dir+"/measurement.txt",shorten(measurement,66));
            "," + drawText(dir,"measurement",18,"0xD6E4FF","559","478") +
                ":enable='gte(t,1.25)'" +=> base;
        }
    } else if (!picture.length() || still) {
        processSteps(script) @=> string steps[];
        for (0=>int i;i<steps.size();i++) {
            "stage"+i => string name;
            writeText(dir+"/"+name+".txt",(i+1)+"  /  "+shorten(steps[i],48));
            "," + drawText(dir,name,19,"0xD6E4FF","570",Std.itoa(195+i*59))
                + ((still || measurement.length()) ? ":enable='between(t,"+(i*1.1/steps.size())+",1.14)'" :
                           ":enable='gte(t,"+(i*2.5/steps.size())+")'") +=> base;
            if (!still && i<steps.size()-1)
                (",drawbox=x=570:y="+(230+i*59)+":w=565:h=1:color="+color+"@0.28:t=fill") +=> base;
        }
        if (measurement.length()) {
            writeText(dir+"/measurement.txt",foldTitle(shorten(measurement,92)));
            "," + drawText(dir,"measurement",24,color,"570","235") +
                ":line_spacing=-10:enable='gte(t,1.15)'" +=> base;
        }
    }
    if (!audioGroup)
        "," + drawText(dir,"motion",30,color,"'75+94*t'","450") +=> base;
    base + ",format=yuv420p[out]" => string filters;
    writeText(dir + "/scene.ffgraph", filters);
    "" => string overlayInput;
    if (picture.length()) {
        if (picture.find(".ffconcat")>=0) "-f concat -safe 1 " +=> overlayInput;
        "-i " + picture + " " +=> overlayInput;
    }
    run(ffmpeg + "-f lavfi -i color=c=0x080D1C:s=1280x720:r=24 "
        + overlayInput + "-filter_complex_threads 1 -filter_complex \"" + filters + "\" "
        + "-y -map \"[out]\" -an -frames:v " + framesPerScene
        + " -c:v libx264 -preset veryfast -crf 19 -threads 2 -movflags +faststart " + partPath,
        "could not encode " + family + ". See FFmpeg output.");
}

fun void composeMusic(string path, dur duration) {
    TriOsc melody => Envelope leadShape => Gain music => WvOut writer => blackhole;
    SinOsc bass => Envelope bassShape => music;
    TriOsc pluck => Envelope pluckShape => music;
    Noise shaker => HPF high => Envelope shakerShape => music;
    4100 => high.freq;
    0.22 => music.gain;
    0.54 => melody.gain;
    0.40 => bass.gain;
    0.24 => pluck.gain;
    0.11 => shaker.gain;
    8::ms => leadShape.duration => bassShape.duration => pluckShape.duration => shakerShape.duration;
    path => writer.wavFilename;
    [48, 45, 41, 43] @=> int roots[];
    [12,16,19,21,19,16,14,16, 12,16,19,24,21,19,16,14] @=> int tune[];
    now + duration => time finish;
    for (0 => int pulse; now < finish; pulse++) {
        roots[(pulse / 16) % roots.size()] => int root;
        Std.mtof(root + 12 + tune[pulse % tune.size()]) => melody.freq;
        Std.mtof(root - 12 + (pulse % 8 == 4 ? 7 : 0)) => bass.freq;
        Std.mtof(root + 7) => pluck.freq;
        if (pulse % 4 != 3) leadShape.keyOn();
        if (pulse % 4 == 0) bassShape.keyOn();
        if (pulse % 4 == 2) pluckShape.keyOn();
        if (pulse % 2 == 1) shakerShape.keyOn();
        if (now + 83::ms >= finish) {
            finish => now;
            break;
        }
        83::ms => now;
        leadShape.keyOff();
        bassShape.keyOff();
        pluckShape.keyOff();
        shakerShape.keyOff();
        if (now + 42::ms >= finish) finish => now;
        else 42::ms => now;
    }
    writer.closeFile();
}



fun int scopeChange(string line) {
    0 => int quoted;
    0 => int escaped;
    0 => int change;
    for (0 => int i; i < line.length(); i++) {
        line.charAt(i) => int code;
        if (escaped) { 0 => escaped; continue; }
        if (quoted && code == 92) { 1 => escaped; continue; }
        if (code == 34) { !quoted => quoted; continue; }
        if (quoted) continue;
        if (code == 47 && i+1 < line.length() && line.charAt(i+1) == 47) break;
        if (code == 123) change++;
        if (code == 125) change--;
    }
    return change;
}

fun int isIdentifier(string name) {
    if (!name.length()) return 0;
    for (0 => int i; i < name.length(); i++) {
        name.charAt(i) => int c;
        if (!((c >= 65 && c <= 90) || (c >= 97 && c <= 122) || c == 95 ||
            (i > 0 && c >= 48 && c <= 57))) return 0;
    }
    return 1;
}

fun string visualCapture(string family, string script, string args, string prefix) {
    if ((args.length() && family.find("AUD-")!=0 && family.find("ARD-")!=0) ||
        family == "BLD-41" || family == "BLD-42") return "";
    FileIO file;
    if (!file.open(exampleRoot + script, FileIO.READ)) return "";
    "@import \"../../examples/TheGreatProject/ShowreelCapture.ck\";\n" => string source;
    "ShowreelCapture showProcess;\n\"" + prefix + "\" => showProcess.prefix;\n" => string initialize;
    string names[0];
    string types[0];
    0 => int depth;
    0 => int pending;
    0 => int states;
    family.find("AUD-")==0 || family.find("ARD-")==0 => int isAudio;
    ""=>string statement;
    while (file.more()) {
        file.readLine() => string raw;
        raw.trim() => string line;
        if (!line.length() || line.find("//") == 0 || line.find("@import") == 0) {
            raw + "\n" +=> source;
            continue;
        }
        if (initialize.length()) {
            initialize +=> source;
            "" => initialize;
        }
        raw + "\n" +=> source;
        if (!depth) {
            StringTokenizer tokens;
            line.substring(0) => string declaration;
            declaration.replace(",", " ");
            declaration.replace(";", "");
            tokens.set(declaration);
            if (tokens.more()) {
                tokens.next() => string typeName;
                if ((typeName == "RasterImage" || typeName == "RasterLayers" || typeName == "VectorImage" || typeName == "TextFolio" ||
                     typeName == "TextDocument" || typeName == "VideoTimeline" || typeName == "Model3D" ||
                     typeName == "MediaTimelineSession" || typeName == "AudioBuffer" || typeName == "AudioWaveProject" ||
                     typeName == "MediaTimelineMixer" || typeName == "MediaAutomationLane" ||
                     typeName == "KeyframeCurve" || typeName == "MidiSequence") &&
                    line.find("(") < 0 && line.find("[") < 0 && line.find("=") < 0) {
                    while (tokens.more()) {
                        tokens.next() => string object;
                        if (!isIdentifier(object)) break;
                        object => string existing;
                        if (names.size() < 12) { names << existing; types << typeName; }
                    }
                }
            }
            if (line.find("check(") == 0) {
                1 => pending;
                ""=>statement;
            }
            if (!isAudio) for (0 => int i; i < names.size(); i++)
                if (line.find(names[i]+".") == 0) 1 => pending;
            if (isAudio && !pending && line.find("<<<")!=0 && line.charAt(line.length()-1)==59)
                for (0=>int i;i<names.size();i++)
                    if (line.find(names[i]+".")==0 || line.find("("+names[i]+",")>=0) {
                        1=>pending;
                        ""=>statement;
                    }
        }
        if (pending) statement+" "+line=>statement;
        scopeChange(line) +=> depth;
        if (!depth && pending && line.charAt(line.length()-1) == 59 && names.size() && states<12 && family!="BLD-46") {
            if (isAudio) {
                line.rfind("\"")=>int endQuote;
                -1=>int startQuote;
                if (endQuote>0) line.substring(0,endQuote).rfind("\"")=>startQuote;
                if (startQuote>=0)
                    line.substring(startQuote,endQuote-startQuote+1)+" => showProcess.action;\n" +=> source;
                else "\"Updated state\" => showProcess.action;\n" +=> source;
            }
            // Prefer a result object, then fall back to the earliest initialized input.
            "showProcess.count => int showBefore" + states + ";\n" +=> source;
            for (names.size()-1 => int j; j>=0 && !isAudio; j--) {
                if (names[j] == "result" || names[j] == "output" || names[j] == "processed" ||
                    types[j] == "MediaTimelineSession" || types[j] == "RasterLayers" || types[j] == "VideoTimeline")
                    "if(showProcess.count == showBefore" + states + ") showProcess.frame(" + names[j] + ");\n" +=> source;
            }
            if (isAudio) for (names.size()-1=>int j;j>=0;j--)
                if (statement.find(names[j]+".")>=0 || statement.find("("+names[j])>=0 ||
                    statement.find(","+names[j]+")")>=0 ||
                    (types[j]=="MediaTimelineSession" && statement.find("playlist.")>=0))
                    "if(showProcess.count == showBefore" + states + ") showProcess.frame(" + names[j] + ");\n" +=> source;
            for (0 => int j;j<names.size() && !isAudio;j++)
                "if(showProcess.count == showBefore" + states + ") showProcess.frame(" + names[j] + ");\n" +=> source;
            states++;
            0 => pending;
            "" => statement;
        }
    }
    file.close();
    if (!names.size()) return "";
    if (family=="BLD-46") "\nshowProcess.skeletal();\n" +=> source;
    else for (0 => int i; i < names.size(); i++) {
        if (types[i] == "Model3D" && family=="BLD-47")
            "\nshowProcess.blendMotion(" + names[i] + ");\n" +=> source;
        else if (types[i] == "Model3D" || types[i] == "VideoTimeline" ||
                 (types[i] == "VectorImage" && (family=="GLX-16" || family=="GLX-17" ||
                                               family=="GLX-18" || family=="GLX-19")))
            "\nshowProcess.motion(" + names[i] + ");\n" +=> source;
    }
    source.replace("@import \"../../../", "@import \"../../");
    source.replace("me.dir()", "\"" + exampleRoot + family + "/\"");
    prefix + "capture.ck" => string capture;
    writeText(capture, source);
    return capture;
}

fun string processSequence(string prefix, string dir) {
    string filenames[0];
    prefix.substring(dir.length()+1) => string stem;
    for (0 => int i; i<60; i++) {
        stem + "step-" + i + ".png" => string name;
        if (!exists(dir+"/"+name)) break;
        filenames << name;
    }
    if (filenames.size() < 2) return "";
    "ffconcat version 1.0\n" => string list;
    for (0=>int i;i<filenames.size();i++) {
        "file '" + filenames[i] + "'\n"
            + "duration " + (2.5/filenames.size()) + "\n" +=> list;
    }
    "file '" + filenames[filenames.size()-1] + "'\n" +=> list;
    prefix + "process.ffconcat" => string path;
    writeText(path,list);
    return path;
}

fun string[] processSteps(string script) {
    FileIO file;
    string steps[0];
    if (!file.open(exampleRoot+script,FileIO.READ)) return steps;
    while (file.more()) {
        file.readLine().trim() => string line;
        if (line.find("//")==0 || line.find("<<<")>=0 || line.find("@import")==0) continue;
        line.find("\");") => int last;
        if(last < 0) continue;
        last-1 => int first;
        while (first >= 0 && line.charAt(first)!=34) first--;
        if (first < 0 || last-first<5 || line.find("me.exit")>=0) continue;
        line.substring(first+1,last-first-1) => string caption;
        if (caption.find(":")>=0 || caption.find("\\")>=0) continue;
        steps << caption;
    }
    file.close();
    if (!steps.size()) {
        steps << "Set up the input" << "Apply the ChucK operation" << "Check the change";
    }
    if (steps.size()>4) {
        [steps[0],steps[steps.size()/3],steps[2*steps.size()/3],steps[steps.size()-1]] @=> steps;
    }
    return steps;
}

fun void renderFamily(string row, string dir, int index, int total, string partPath) {
    field(row, 0) => string family;
    " AUD-13 AUD-15 AUD-18 AUD-19 AUD-21 AUD-22 AUD-23 AUD-40 AUD-42 AUD-43 AUD-44 AUD-55 AUD-56 AUD-57 AUD-58 AUD-59 AUD-64 ARD-09 ARD-10 ARD-11 ARD-12 ARD-13 ARD-14 ARD-15 ARD-16 ARD-17 ARD-18 ARD-19 ARD-20 ARD-37 ARD-39 ARD-40 ARD-42 ARD-43 " => string audioProofs;
    if (audioProofs.find(" "+family+" ")>=0) {
        dir + "/" + family + "-" + Std.rand2(10000000,99999999) + "-demo-" => string prefix;
        dir + "/" + family + "-demo.log" => string logPath;
        run("chuck --silent --chugin-path-user:" + nativePlugins + " --chugin-path-packages: "
            + exampleRoot + "ShowreelAudio.ck:" + family.substring(0,3) + ":" + Std.atoi(family.substring(4))
            + ":" + prefix + " > " + logPath + " 2>&1", "audio demonstration failed. See " + logPath);
        readEvidence(logPath) @=> string report[];
        require(!report[0].length() && exists(prefix+"result.mkv"),"audio demonstration incomplete. See " + logPath);
        chout <= "Recording " <= family <= " with animated audio data" <= IO.newline();
        renderScene(dir,family,field(row,3),field(row,4),prefix+"result.mkv",
                    field(row,1),"",index,total,partPath);
        return;
    }
    if (family.find("GIM-")==0 || family.find("GLX-")==0 || family.find("BLD-")==0 ||
        family.find("KDN-")==0 || family.find("SCR-")==0) {
        (family.find("GIM-")==0 ? "ShowreelRaster.ck" :
            (family.find("GLX-")==0 ? "ShowreelVector.ck" :
                (family.find("BLD-")==0 ? "ShowreelModel.ck" :
                    (family.find("KDN-")==0 ? "ShowreelVideo.ck" : "ShowreelFolio.ck")))) => string producer;
        dir + "/" + family + "-" + Std.rand2(10000000,99999999) + "-demo-" => string prefix;
        dir + "/" + family + "-demo.log" => string logPath;
        run("chuck --silent --chugin-path-user:" + nativePlugins + " --chugin-path-packages: "
            + exampleRoot + producer + ":" + Std.atoi(family.substring(4)) + ":" + prefix
            + " > " + logPath + " 2>&1", "visual demonstration failed. See " + logPath);
        readEvidence(logPath) @=> string report[];
        require(!report[0].length() && exists(prefix+"result.mkv"),
                "visual demonstration incomplete. See " + logPath);
        chout <= "Recording " <= family <= " with a production-scale canvas" <= IO.newline();
        renderScene(dir,family,field(row,3),field(row,4),prefix+"result.mkv",
                    field(row,1),"",index,total,partPath);
        return;
    }
    "" => string failedLog;
    for (1 => int slot; slot <= 9; 4 +=> slot) {
        field(row, slot) => string script;
        if (!script.length()) break;
        field(row, slot + 1) => string args;
        args.replace("$", dir + "/");
        dir + "/" + family + "-" + slot + "-" + Std.rand2(10000000, 99999999) + "-" => string prefix;
        args.replace("%", prefix);
        dir + "/" + family + "-" + slot + ".log" => string logPath;
        logPath => failedLog;
        "--silent " => string mode;
        if (family == "BLD-41" || family == "BLD-42") "" => mode;
        "chuck " + mode + "--chugin-path-system:" + renderPlugins
            + " --chugin-path-user:" + nativePlugins + " --chugin-path-packages: "
                => string runner;
        runner + exampleRoot + script => string command;
        if (args.length()) ":" + args +=> command;
        visualCapture(family, script, args, prefix) => string capture;
        0 => int captured;
        if (capture.length()) {
            runner + capture => string captureCommand;
            if (args.length()) ":"+args +=> captureCommand;
            Std.system(captureCommand + " > " + prefix + "capture.log 2>&1") => int captureStatus;
            readEvidence(prefix + "capture.log") @=> string captureReport[];
            if (!captureStatus && !captureReport[0].length() && (exists(prefix+"step-0.png") || captureReport[1].length()))
                1 => captured;
            if (!captured && args.length()) {
                prefix + "retry-" => prefix;
                field(row, slot + 1) => args;
                args.replace("$", dir + "/");
                args.replace("%", prefix);
                runner + exampleRoot + script + ":" + args => command;
            }
        }
        // A successful instrumented capture has already executed the example.
        0 => int status;
        string report[];
        if (captured) {
            readEvidence(prefix + "capture.log") @=> report;
        } else {
            Std.system(command + " > " + logPath + " 2>&1") => status;
            readEvidence(logPath) @=> report;
        }
        if (status || report[0].length()) {
            cherr <= family <= " recipe " <= slot <= ": child status " <= status
                <= " " <= report[0] <= IO.newline();
            continue;
        }
        findArtifact(prefix) => string artifact;
        if (!report[1].length() && !artifact.length()) continue;
        processSequence(prefix,dir) => string picture;
        if (!picture.length() && exists(prefix+"step-0.png")) prefix+"step-0.png"=>picture;
        if (!picture.length() && artifact.length() &&
            (artifact.find(".mkv")>=0 || artifact.find(".mp4")>=0 || artifact.find(".gif")>=0)) prefix+artifact => picture;
        if (!picture.length() && artifact.length() &&
            previewArtifact(prefix + artifact, dir + "/preview.png", accent(family), dir))
            dir + "/preview.png" => picture;
        if ((family.find("AUD-")==0 || family.find("ARD-")==0) &&
            (!picture.length() || " ARD-01 ARD-02 ARD-06 ARD-08 ARD-21 ARD-23 ARD-38 ARD-44 ARD-45 ARD-47 ARD-48 ARD-49 ARD-50 ARD-51 ARD-52 ARD-53 ARD-57 ARD-65 ".find(" "+family+" ")>=0)) {
            writeText(prefix+"measured.txt",report[1]+"\n");
            run(runner+exampleRoot+"ShowreelAudioEvidence.ck:"+family+":"+prefix+"measured.txt:"+prefix+"observed-"
                + " > " + prefix + "observed.log 2>&1","could not visualize the measured result for "+family);
            require(exists(prefix+"observed-result.mkv"),"missing visual result for "+family);
            prefix+"observed-result.mkv"=>picture;
        }
        chout <= "Recording " <= family <= " with " <= script <= IO.newline();
        renderScene(dir, family, field(row, slot + 2), field(row, slot + 3),
                    picture, script, report[1], index, total, partPath);
        return;
    }
    require(0, "could not demonstrate " + family + ". See " + failedLog);
}

for (0 => int i; i < families.size(); i++) {
    require(exists(exampleRoot + field(families[i], 1)), "run from the repository root with the examples present");
}
if (me.args() == 1 && me.arg(0) == "plan") {
    for (0 => int i; i < families.size(); i++) {
        chout <= field(families[i], 0) <= "  " <= field(families[i], 1)
            <= "  " <= field(families[i], 3) <= IO.newline();
    }
    chout <= families.size() <= " families, " <= (families.size()*2.5)
        <= " seconds, one procedural music track" <= IO.newline();
    me.exit();
}
require(me.args() == 1 || me.args() == 2, "use :GIM, :GLX, :BLD, :KDN, :SCR, :AUDIO or :plan");
me.arg(0) => string group;
require(group=="GIM" || group=="GLX" || group=="BLD" || group=="KDN" ||
        group=="SCR" || group=="AUDIO", "unknown showreel group");
string selected[0];
for (0=>int i;i<families.size();i++) {
    field(families[i],0) => string family;
    if (family.find(group+"-")==0 || (group=="AUDIO" && (family.find("AUD-")==0 || family.find("ARD-")==0)))
        selected << families[i];
}
require(selected.size()>0,"empty group");
run("if not exist build mkdir build", "could not open the build directory");
Std.rand2(10000000, 99999999) => int runId;
if (me.args() == 2) {
    Std.atoi(me.arg(1)) => runId;
    require(runId >= 10000000 && runId <= 99999999 && Std.itoa(runId) == me.arg(1), "invalid run ID");
}
"build/tgp-series-" + group + "-" + runId => string directory;
if (me.args() == 1) run("mkdir build\\tgp-series-" + group + "-" + runId, "could not create the run directory");
chout <= "Showreel " <= group <= " run ID: " <= runId <= IO.newline();
if (!exists(directory + "/fixtures.ready")) {
    run("copy /Y \"%WINDIR%\\Fonts\\segoeui.ttf\" \"build\\tgp-series-" + group + "-" + runId + "\\font.ttf\" > nul",
        "could not load the Windows Segoe UI font");
    generateFixtures(directory);
    writeText(directory + "/fixtures.ready", "ready\n");
}
FileIO list;
require(list.open(directory + "/parts.ffconcat", FileIO.WRITE), "could not create the recording list");
list <= "ffconcat version 1.0\n";
for (0 => int i; i < selected.size(); i++) {
    "part-" + i + ".mp4" => string partName;
    directory + "/" + partName => string partPath;
    if (!exists(partPath) || !exists(partPath + ".ready")) {
        renderFamily(selected[i],directory,i,selected.size(),partPath);
        writeText(partPath + ".ready",field(selected[i],0)+"\n");
    }
    list <= "file '" <= partName <= "'\n";
}
list.close();
composeMusic(directory+"/music.wav",selected.size()*sceneDuration);
run(ffmpeg + "-y -f concat -safe 1 -i " + directory + "/parts.ffconcat -i " + directory + "/music.wav "
    + "-map 0:v:0 -map 1:a:0 -c:v copy -c:a aac -b:a 160k "
    + "-af afade=t=in:d=0.25,afade=t=out:st=" + (selected.size()*2.5-1.0) + ":d=1 "
    + "-movflags +faststart " + directory + "/" + group + ".mp4",
    "could not record the final MP4");
chout <= "Recorded " <= directory <= "/" <= group <= ".mp4" <= IO.newline();
