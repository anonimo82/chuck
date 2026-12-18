// The Great Project | 389-family procedural showreel
//
// Run in Windows PowerShell from the ChucK repository root.
// Requires ChucK 1.5.5.9, the existing multimedia chugin build, the ChuGL
// readback build for Model-Render-Passes/42, and the FFmpeg already installed by MSYS2.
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
    "GLX-01|Vector-Document-Management/setVectorFrameRate.ck||Set frames per second|VectorIO|Vector-Document-Management/createVectorDocument.ck||Create an editable vector document|VectorIO|Vector-Document-Management/setVectorDuration.ck||Set the animation duration|VectorIO",
    "GLX-02|Vector-Shape-Primitives/drawVectorRectangle.ck||Draw a rectangle|VectorIO|Vector-Shape-Primitives/drawVectorCircle.ck||Draw a circle|VectorIO|Vector-Shape-Primitives/drawVectorEllipse.ck||Draw an ellipse|VectorIO",
    "GLX-03|Vector-Path-Geometry/drawClosedVectorPath.ck||Draw a closed path|VectorIO|Vector-Path-Geometry/moveVectorPathNode.ck||Move a Bézier node|VectorIO|Vector-Path-Geometry/setVectorPathTangent.ck||Set a node tangent|VectorIO",
    "GLX-04|Vector-Path-Editing/removeVectorPathNode.ck||Remove an intermediate path node|VectorIO|Vector-Path-Editing/reverseVectorPathDirection.ck||Reverse the direction of an open path|VectorIO|Vector-Path-Editing/splitVectorBezierSegment.ck||Split a cubic segment into two cubics|VectorIO",
    "GLX-05|Vector-Object-Groups/createVectorGroup.ck||Create a group from two objects|VectorIO|Vector-Object-Groups/deleteVectorGroup.ck||Delete a group and its children|VectorIO|Vector-Object-Groups/renameVectorGroup.ck||Name a group in the hierarchy|VectorIO",
    "GLX-06|Vector-Layers-and-Hierarchy/createVectorLayer.ck||Create an editable layer|VectorIO|Vector-Layers-and-Hierarchy/nestVectorLayers.ck||Create a child layer|VectorIO|Vector-Layers-and-Hierarchy/convertVectorGroupToLayer.ck||Promote a group to a layer|VectorIO",
    "GLX-07|Vector-Geometric-Transforms/translateVectorShape.ck||Translate a shape in canvas units|VectorIO|Vector-Geometric-Transforms/scaleVectorAxes.ck||Scale the axes independently|VectorIO|Vector-Geometric-Transforms/reflectVectorShape.ck||Reflect a shape across a vertical line|VectorIO",
    "GLX-08|Vector-Fill-Styles/setVectorFillOpacity.ck||Set fill alpha|VectorIO|Vector-Fill-Styles/setVectorSolidFill.ck||Apply a uniform RGB fill|VectorIO|Vector-Fill-Styles/fillVectorWithNonzeroRule.ck||Fill paths using the nonzero winding rule|VectorIO",
    "GLX-09|Vector-Stroke-Styles/setVectorMiterLimit.ck||Cap the length of sharp miter joins|VectorIO|Vector-Stroke-Styles/setVectorStrokeCaps.ck||Select butt, round, or square caps|VectorIO|Vector-Stroke-Styles/setVectorStrokeOpacity.ck||Change the stroke alpha|VectorIO",
    "GLX-10|Vector-Gradients/moveVectorGradientStop.ck||Change the offset of a color stop|VectorIO|Vector-Gradients/moveVectorRadialGradientFocus.ck||Move the focus independently of the radial center|VectorIO|Vector-Gradients/recolorVectorGradientStop.ck||Change a stop color|VectorIO",
    "GLX-11|Vector-Clipping-and-Masks/clipVectorWithPathMask.ck||Clip vector artwork to a path|VectorIO|Vector-Clipping-and-Masks/maskVectorWithAlpha.ck||Apply the mask path opacity to the artwork|VectorIO|Vector-Clipping-and-Masks/invertVectorPathMask.ck||Keep the area outside a mask path|VectorIO",
    "GLX-12|Vector-Path-Modifiers/zigzagVectorPath.ck||Add zigzags to a line|VectorIO|Vector-Path-Modifiers/setVectorTrimStart.ck||Trim the first quarter of an open path|VectorIO|Vector-Path-Modifiers/offsetVectorTrimWindow.ck||Shift a trim window along an open path|VectorIO",
    "GLX-13|Vector-Repeaters/setVectorRepeaterCount.ck||Render the original plus two additional copies|VectorIO|Vector-Repeaters/scaleVectorCopies.ck||Scale successive copies around a shared anchor|VectorIO|Vector-Repeaters/translateVectorCopies.ck||Repeat an object with a progressive translation|VectorIO",
    "GLX-14|Vector-Animation-Keyframes/insertVectorKeyframe.ck||Insert an intermediate scalar key|KeyframeIO|Vector-Animation-Keyframes/deleteVectorKeyframe.ck||Delete a key from the curve|KeyframeIO|Vector-Animation-Keyframes/editVectorKeyframeValue.ck||Change the value at a fixed key time|KeyframeIO",
    "GLX-15|Vector-Keyframe-Interpolation-and-Easing/holdVectorKeyframeValue.ck||Hold a value until the next key|KeyframeIO|Vector-Keyframe-Interpolation-and-Easing/easeInVectorKeyframes.ck||Accelerate from the initial key|KeyframeIO|Vector-Keyframe-Interpolation-and-Easing/sampleVectorLinearInterpolation.ck||Sample a constant rate of change|KeyframeIO",
    "GLX-16|Vector-Shape-Morphing/interpolateVectorPathNodes.ck||Interpolate the positions of corresponding nodes|VectorIO|Vector-Shape-Morphing/interpolateVectorPathTangents.ck||Interpolate cubic control points|VectorIO|Vector-Shape-Morphing/morphCompatibleVectorPaths.ck||Interpolate between compatible closed paths|VectorIO",
    "GLX-17|Vector-Motion-Trajectories/sampleVectorPositionOnTrajectory.ck||Sample an object position along a trajectory|VectorIO",
    "GLX-18|Vector-Compositions-and-Instances/createVectorComposition.ck||Snapshot a vector shape as a reusable composition|VectorIO|Vector-Compositions-and-Instances/duplicateVectorCompositionInstance.ck||Duplicate an instance while preserving the shared resource|VectorIO|Vector-Compositions-and-Instances/instantiateVectorComposition.ck||Make two instances share a composition resource|VectorIO",
    "GLX-19|Vector-Animation-Timing/setVectorLayerStartTime.ck||Set the first visible instant of a layer|VectorIO|Vector-Animation-Timing/setVectorLayerEndTime.ck||Set the exclusive end of the visible span of a layer|VectorIO|Vector-Animation-Timing/offsetVectorInstanceTime.ck||Delay the start of a composition instance|VectorIO",
    "GLX-20|Vector-Text-and-Typography/createVectorTextObject.ck||Add a text object with editable content|VectorIO|Vector-Text-and-Typography/editVectorTextContent.ck||Replace the wording of a text object|VectorIO|Vector-Text-and-Typography/chooseVectorTextFont.ck||Choose a font family for vector text|VectorIO",
    "GLX-21|Vector-Embedded-Raster-Images/embedPixelsInVectorDocument.ck||Embed RGBA pixels directly into a vector document|VectorIO",
    "GLX-22|Raster-to-Vector-Tracing/countVectorTraceColors.ck||Count detected visible colors within the palette capacity|VectorIO|Raster-to-Vector-Tracing/sortVectorTraceColors.ck||Order detected palette colors by packed RGB|VectorIO|Raster-to-Vector-Tracing/detectVectorTracePalette.ck||Derive a palette from visible pixel frequencies|VectorIO",
    "GLX-23|Vector-Shared-Resources-and-Palettes/collectVectorDocumentPalette.ck||Collect the unique colors from document paint|VectorIO|Vector-Shared-Resources-and-Palettes/registerVectorSharedColor.ck||Register a shared color resource|VectorIO|Vector-Shared-Resources-and-Palettes/replaceVectorSharedFont.ck||Change the font for text objects using the same family|VectorIO",
    "GLX-24|Vector-Alignment-and-Distribution/alignVectorObjectsToCanvas.ck||Align right edges against the canvas|VectorIO|Vector-Alignment-and-Distribution/alignVectorObjectsToSelectionBounds.ck||Align objects to the selection bounding box|VectorIO|Vector-Alignment-and-Distribution/distributeVectorObjectsVertically.ck||Space objects vertically across the canvas|VectorIO",
    "GLX-25|Vector-Rendering/renderVectorAtOutputResolution.ck||Choose render dimensions different from the canvas|VectorIO|Vector-Rendering/renderSelectedVectorObjects.ck||Render only a selected subset|VectorIO",
    "GLX-26|Vector-Animation-and-File-Export/exportVectorMovie.ck|%result.mkv|Export Vector Movie|VideoTimelineExport",
    "GLX-27|Vector-Format-Compatibility/checkVectorExportCompatibility.ck||Check Vector Export Compatibility|VectorIO",
    "GLX-29|Vector-Procedural-and-Batch-Processing/generateVectorShapesProgrammatically.ck||Create and position shapes from computed values|VectorIO|Vector-Procedural-and-Batch-Processing/processVectorDocumentsInBatch.ck||Apply a resizing operation to several independent documents|VectorIO|Vector-Procedural-and-Batch-Processing/useVectorPixelsInRasterPipeline.ck||Extend vector output by passing pixels to raster processing|VectorIO / RasterIO",
    "GIM-01|Raster-Canvas-and-Image-Geometry/resizeRasterCanvas.ck||Expand a canvas while moving its pixels|RasterIO|Raster-Canvas-and-Image-Geometry/clearRasterCanvas.ck||Release the current image buffer|RasterIO|Raster-Canvas-and-Image-Geometry/readRasterCanvasDimensions.ck||Query the dimensions in pixels|RasterIO",
    "GIM-02|Raster-Layers-and-Layer-Groups/flattenRasterLayerStack.ck||Flatten visible layers into one raster layer|RasterIO|Raster-Layers-and-Layer-Groups/renameRasterLayer.ck||Set and retrieve a layer name|RasterIO|Raster-Layers-and-Layer-Groups/lockRasterLayer.ck||Protect a raster layer against edits|RasterIO",
    "GIM-03|Raster-Layer-Compositing-and-Blend-Modes/blendRasterColor.ck||Composite two colors using color|RasterIO|Raster-Layer-Compositing-and-Blend-Modes/blendRasterDarken.ck||Composite two colors using darken|RasterIO|Raster-Layer-Compositing-and-Blend-Modes/blendRasterLighten.ck||Composite two colors using lighten|RasterIO",
    "GIM-04|Raster-Color-and-Alpha-Channels/readRasterChannelAtPixel.ck||Read a channel from one pixel|RasterIO|Raster-Color-and-Alpha-Channels/extractRasterChannel.ck||Extract a channel as an independent array|RasterIO|Raster-Color-and-Alpha-Channels/initializeRasterAlphaChannel.ck||Initialize raw alpha to fully opaque|RasterIO",
    "GIM-05|Raster-Layer-Masks/createRasterLayerMask.ck||Create a uniform layer mask|RasterIO|Raster-Layer-Masks/copyRasterAlphaToMask.ck||Initialize mask coverage from layer alpha|RasterIO|Raster-Layer-Masks/invertRasterLayerMask.ck||Invert mask coverage|RasterIO",
    "GIM-06|Raster-Selections/selectWholeRasterCanvas.ck||Set every pixel to selected|RasterIO|Raster-Selections/selectRasterEllipse.ck||Create an elliptical selection|RasterIO|Raster-Selections/restoreRasterSelectionSnapshot.ck||Restore saved selection coverage|RasterIO",
    "GIM-07|Raster-Work-Paths/createRasterWorkPath.ck||Create an editable path for raster work|VectorIO|Raster-Work-Paths/createRasterBezierPath.ck||Create a path with a cubic Bézier segment|VectorIO|Raster-Work-Paths/deleteRasterWorkPath.ck||Remove a work path from the document|VectorIO",
    "GIM-08|Raster-Geometric-Transforms/warpRasterPerspective.ck||Warp pixels with a projective denominator|RasterIO|Raster-Geometric-Transforms/interpolateRasterWarpSamples.ck||Blend adjacent samples during a raster warp|RasterIO|Raster-Geometric-Transforms/chooseRasterWarpBorders.ck||Compare transparent and clamped warp borders|RasterIO",
    "GIM-09|Raster-Local-Deformation/contractRasterDeformationLocally.ck||Create inward radial displacement|MediaGeometry|Raster-Local-Deformation/expandRasterDeformationLocally.ck||Create outward radial displacement|MediaGeometry|Raster-Local-Deformation/editRasterDeformationControlPoint.ck||Write and read a specific grid control point|MediaGeometry",
    "GIM-10|Raster-Painting-Tools/drawRasterFilledCircle.ck||Draw a filled circle|RasterIO|Raster-Painting-Tools/drawRasterFilledRectangle.ck||Fill a rectangular region of pixels|RasterIO|Raster-Painting-Tools/drawRasterLine.ck||Draw a line between two raster coordinates|RasterIO",
    "GIM-11|Raster-Brush-Dynamics/spaceRasterBrushStamps.ck||Use stamp spacing to leave gaps along a stroke|RasterIO|Raster-Brush-Dynamics/simulateRasterBrushPressure.ck||Map simulated pressure to dab force|RasterIO|Raster-Brush-Dynamics/scatterRasterBrushStamps.ck||Scatter stamps about a nominal brush position|RasterIO",
    "GIM-12|Raster-Fills-Patterns-and-Gradients/fillRasterSelectionUniformly.ck||Fill the selected area with a uniform color|RasterIO|Raster-Fills-Patterns-and-Gradients/fillRasterContiguousRegion.ck||Flood-fill the connected region at a seed pixel|RasterIO|Raster-Fills-Patterns-and-Gradients/fillRasterMatchingColor.ck||Recolor all matching pixels even if disconnected|RasterIO",
    "GIM-13|Raster-Local-Retouching/blurRasterSelectionLocally.ck||Soften a bright local spot with a box filter|RasterIO|Raster-Local-Retouching/darkenRasterSelectionLocally.ck||Darken only the selected pixel|RasterIO|Raster-Local-Retouching/sharpenRasterSelectionLocally.ck||Sharpen the selected sample against its neighbors|RasterIO",
    "GIM-14|Raster-Color-Models-and-Pixel-Precision/convertRasterRgbToLab.ck||Convert encoded red to D65 Lab|MediaAnalysis|Raster-Color-Models-and-Pixel-Precision/linearizeRasterSrgb.ck||Decode perceptual sRGB values into linear light|MediaAnalysis|Raster-Color-Models-and-Pixel-Precision/convertRasterLabToLch.ck||Convert Lab chromatic axes to chroma and hue|MediaAnalysis",
    "GIM-15|Raster-Color-and-Tonal-Adjustments/shiftRasterHue.ck||Rotate encoded HSV hue by 120 degrees|RasterIO|Raster-Color-and-Tonal-Adjustments/warmRasterColorTemperature.ck||Warm neutral gray with opposing red and blue gains|RasterIO|Raster-Color-and-Tonal-Adjustments/scaleRasterSaturation.ck||Reduce HSV saturation while holding value|RasterIO",
    "GIM-16|Raster-Histograms-and-Image-Analysis/sampleRasterPixelColor.ck||Sample the RGBA values at one image coordinate|RasterIO|Raster-Histograms-and-Image-Analysis/measureMedianRasterChannel.ck||Sample the median of a regional red channel|RasterIO / MediaAnalysis|Raster-Histograms-and-Image-Analysis/countRasterValuesInRange.ck||Count regional samples within an inclusive interval|RasterIO / MediaAnalysis",
    "GIM-17|Raster-Blur-and-Smoothing-Filters/filterRasterWithMedian.ck||Remove an impulse with a median filter|RasterIO|Raster-Blur-and-Smoothing-Filters/smoothRasterWithMeanCurvature.ck||Apply one curvature-flow smoothing step|RasterIO|Raster-Blur-and-Smoothing-Filters/denoiseRasterWithWaveletStages.ck||Soft-threshold multiscale wavelet detail|RasterIO",
    "GIM-18|Raster-Sharpening-and-Restoration/sharpenRasterWithUnsharpMask.ck||Increase local contrast with an unsharp mask|RasterIO|Raster-Sharpening-and-Restoration/highPassRasterDetail.ck||Extract high-frequency detail centered on neutral gray|RasterIO|Raster-Sharpening-and-Restoration/removeRasterImpulseNoise.ck||Remove an isolated noise spike using thresholded median denoising|RasterIO",
    "GIM-19|Raster-Geometric-Distortion-Filters/rippleRasterRadially.ck||Apply concentric radial ripples|RasterIO|Raster-Geometric-Distortion-Filters/twistRasterLocally.ck||Swirl pixels around a local center|RasterIO|Raster-Geometric-Distortion-Filters/distortRasterSpherically.ck||Distort the grid with a spherical radial map|RasterIO",
    "GIM-20|Raster-Light-and-Shadow-Effects/softenRasterWithGlow.ck||Add soft glow based on blurred luminance|RasterIO|Raster-Light-and-Shadow-Effects/renderRasterSupernovaGlow.ck||Draw a radial supernova-style glow|RasterIO|Raster-Light-and-Shadow-Effects/castRasterInnerShadow.ck||Darken the subject at an inward shadow edge|RasterIO",
    "GIM-21|Raster-Noise-and-Pixel-Perturbation/perturbRasterHsvChannels.ck||Add bounded hue, saturation and value noise|RasterIO|Raster-Noise-and-Pixel-Perturbation/perturbRasterCielchChannels.ck||Add noise to CIELCH lightness, chroma and hue|RasterIO|Raster-Noise-and-Pixel-Perturbation/pickRasterNeighborColors.ck||Replace pixels from their immediate neighborhood|RasterIO",
    "GIM-22|Raster-Edge-Detection/detectRasterSobelEdges.ck||Estimate an edge with a Sobel gradient|RasterIO|Raster-Edge-Detection/detectRasterFiniteDifferenceGradient.ck||Measure a gradient with central differences|RasterIO|Raster-Edge-Detection/colorRasterEdgesWithNeon.ck||Tint an edge with a neon-like Sobel response|RasterIO",
    "GIM-23|Raster-Convolution-Morphology-and-Pixel-Arithmetic/dilateRasterRedChannel.ck||Grow a bright red region by a one-pixel radius|RasterIO|Raster-Convolution-Morphology-and-Pixel-Arithmetic/convolveRasterWithCustomKernel.ck||Smooth a raster with a custom weighted kernel|RasterIO|Raster-Convolution-Morphology-and-Pixel-Arithmetic/addRasterPixelValues.ck||Add channel values from two rasters|RasterIO",
    "GIM-24|Raster-Artistic-Effects-and-Segmentation/textureRasterLikeCanvas.ck||Add a weave-like intensity texture to a flat raster|RasterIO|Raster-Artistic-Effects-and-Segmentation/textureRasterLikeTextile.ck||Add a fine textile luminance modulation|RasterIO|Raster-Artistic-Effects-and-Segmentation/stylizeRasterWithImpressionistStrokes.ck||Apply seeded gradient-oriented brush strokes|RasterIO",
    "GIM-25|Raster-Decorative-Effects/ageRasterPhotograph.ck||Add vintage tint and shading|RasterIO|Raster-Decorative-Effects/stainRasterWithProceduralColor.ck||Place seeded decorative stains|RasterIO|Raster-Decorative-Effects/renderRasterChromeStencil.ck||Apply chrome-like tonal remapping|RasterIO",
    "GIM-26|Raster-Texture-Mapping-and-Projections/remapRasterRelativeCoordinates.ck||Use a relative offset field to translate a row|RasterIO|Raster-Texture-Mapping-and-Projections/remapRasterAbsoluteCoordinates.ck||Reverse a row using absolute source coordinates|RasterIO|Raster-Texture-Mapping-and-Projections/blendRasterTextureSeam.ck||Blend opposite edge samples for seamless repetition|RasterIO",
    "GIM-27|Raster-Procedural-Patterns-and-Noise/paintRasterCellularNoise.ck||Generate cellular distance noise|RasterIO|Raster-Procedural-Patterns-and-Noise/paintRasterPerlinNoise.ck||Generate coherent Perlin gradient noise|RasterIO|Raster-Procedural-Patterns-and-Noise/generateRasterGrid.ck||Generate a periodic line grid|RasterIO",
    "GIM-28|Raster-Text-and-Typography/convertRasterTextSourceToPaths.ck||Turn editable text into vector glyph outlines|VectorIO|Raster-Text-and-Typography/rasterizeTextToImageBuffer.ck||Render a text document to a separate raster image|TextIO / RasterIO|Raster-Text-and-Typography/setRasterTextColor.ck||Paint raster text in blue|TextIO / RasterIO",
    "GIM-29|Raster-Frame-Sequences-and-Animation/timeRasterSequenceFrames.ck||Store an independent duration for each frame|RasterIO|Raster-Frame-Sequences-and-Animation/createRasterSequenceFrames.ck||Append independent image frames to a sequence|RasterIO|Raster-Frame-Sequences-and-Animation/duplicateRasterSequenceFrame.ck||Copy a frame into another sequence position|RasterIO",
    "GIM-30|Raster-File-Import-and-Export/exportRasterImage.ck|%result.png|Export Raster Image|RasterIO",
    "GIM-31|Raster-File-Metadata-and-Profiles/setRasterDpi.ck|$source.tiff:%result.tiff|Set Raster Dpi|RasterIO",
    "GIM-32|Raster-Effect-Chains/blendRasterEffect.ck||Blend raster effect|RasterIO|Raster-Effect-Chains/setRasterEffectOpacity.ck||Set raster effect opacity|RasterIO|Raster-Effect-Chains/chainRasterEffects.ck||Chain raster effects|RasterIO",
    "GIM-34|Raster-Reusable-Resources/enumerateFontsForRasterText.ck||List installed font families available to raster text|TextIO|Raster-Reusable-Resources/duplicateRasterBrushResource.ck||Copy a raster brush before recoloring it|RasterIO|Raster-Reusable-Resources/removeRasterPatternFromCollection.ck||Remove a pattern resource from a caller-owned collection|RasterIO",
    "GIM-35|Raster-Batch-Processing-and-Automation/processRasterHeadlessly.ck||Process a raster image without a window or device|RasterIO|Raster-Batch-Processing-and-Automation/repeatRasterChannelAdjustment.ck||Repeat a small tone change over an image|RasterIO|Raster-Batch-Processing-and-Automation/validateRasterEditInput.ck||Validate pixel arrays and preserve the original raster on failure|RasterIO",
    "GIM-36|Raster-Guides-Grids-and-Alignment/alignRasterObjectCenter.ck||Anchor the center of a raster object to a guide|MediaGeometry|Raster-Guides-Grids-and-Alignment/alignRasterObjectToRightEdge.ck||Anchor the right edge of a raster object to a guide|MediaGeometry|Raster-Guides-Grids-and-Alignment/distributeRasterObjectsEvenly.ck||Distribute four raster positions evenly between reference coordinates|MediaGeometry",
    "BLD-01|Model-Scenes/createModelScene.ck||Materialize a generated model in an independent scene|ModelSceneLibrary|Model-Scenes/removeModelScene.ck||Remove a scene snapshot from its library|ModelSceneLibrary|Model-Scenes/createMultipleModelScenes.ck||Keep two independently managed scenes|ModelSceneLibrary",
    "BLD-02|Model-Mesh-Objects-and-Instances/createModelMeshObject.ck||Attach a generated mesh object to a scene node|ChuGL|Model-Mesh-Objects-and-Instances/shareModelInstanceGeometry.ck||Reuse geometry with independent object placement|ChuGL|Model-Mesh-Objects-and-Instances/cloneModelMeshIndependently.ck||Make an independent copy of editable mesh data|ModelIO",
    "BLD-03|Model-Object-Collections/createModelObjectCollection.ck||Create an empty model collection|ModelSceneCollection|Model-Object-Collections/addModelObjectToCollection.ck||Reference an object from a collection without reparenting it|ModelSceneCollection|Model-Object-Collections/nestModelObjectCollections.ck||Traverse a nested collection hierarchy|ModelSceneCollection",
    "BLD-04|Model-Object-Transforms/scaleModelObjectByAxis.ck||Scale each local axis independently|ChuGL|Model-Object-Transforms/readModelLocalCoordinates.ck||Read object coordinates relative to its parent|ChuGL|Model-Object-Transforms/readModelWorldCoordinates.ck||Derive world coordinates from parent and child positions|ChuGL",
    "BLD-05|Model-Hierarchy-and-Parenting/assignModelObjectParent.ck||Attach an object under a transform node|ChuGL|Model-Hierarchy-and-Parenting/detachModelObjectParent.ck||Detach an object from a hierarchy|ChuGL|Model-Hierarchy-and-Parenting/inheritModelParentTransform.ck||Inherit rotation and scaling from a parent|ChuGL",
    "BLD-06|Model-View-Layers-and-Visibility/excludeModelObjectFromView.ck||Exclude one mesh by object identity|ModelSceneCollection|Model-View-Layers-and-Visibility/instantiateModelViewLayer.ck||Materialize a programmatically selected view layer|ModelSceneCollection|Model-View-Layers-and-Visibility/excludeModelCollectionFromView.ck||Exclude a nested collection from a model view|ModelSceneCollection",
    "BLD-07|Model-Mesh-Primitives/createModelCubePrimitive.ck||Create indexed cube geometry|ChuGL|Model-Mesh-Primitives/createModelIcospherePrimitive.ck||Subdivide an icosphere twice|ModelIO|Model-Mesh-Primitives/createModelTorusPrimitive.ck||Create an indexed torus|ChuGL",
    "BLD-08|Model-Mesh-Topology/inspectModelMeshVertices.ck||Read a mesh vertex by axis|ModelIO|Model-Mesh-Topology/createModelQuadFace.ck||Create a mesh with an editable quadrilateral|ModelIO|Model-Mesh-Topology/readModelMeshFaceIndices.ck||Inspect the vertex indices of a face|ModelIO",
    "BLD-09|Model-Face-and-Edge-Editing/fillModelBoundaryFace.ck||Fill a perimeter using existing mesh vertices|ModelIO|Model-Face-and-Edge-Editing/extrudeModelMeshFace.ck||Extrude a quad to create a cap and side walls|ModelIO|Model-Face-and-Edge-Editing/insetModelMeshFace.ck||Inset a convex face and retain a surrounding border|ModelIO",
    "BLD-10|Model-Triangulation-and-Subdivision/subdivideModelMeshTriangles.ck||Split each triangle into four using shared midpoints|ModelIO|Model-Triangulation-and-Subdivision/triangulateModelConcavePolygon.ck||Triangulate a concave polygon in place|ModelIO|Model-Triangulation-and-Subdivision/quadrangulateModelFace.ck||Split a face into quads around its center|ModelIO",
    "BLD-11|Model-Mesh-Cleanup-and-Retopology/simplifyModelPlanarFaces.ck||Simplify eligible adjacent coplanar faces in one pass|ModelIO|Model-Mesh-Cleanup-and-Retopology/dissolveModelInteriorEdge.ck||Remove a coplanar diagonal while preserving the boundary|ModelIO|Model-Mesh-Cleanup-and-Retopology/weldModelDuplicateVertices.ck||Merge vertices with identical positions and attributes|ModelIO",
    "BLD-12|Model-Mesh-Cutting-and-Sections/bisectModelMeshWithPlane.ck||Split the triangles of a mesh along a plane|ModelIO|Model-Mesh-Cutting-and-Sections/sectionModelMeshAtPlane.ck||Query the geometric section without editing either triangle|ModelIO|Model-Mesh-Cutting-and-Sections/cutModelMeshWithGeometry.ck||Split triangles using a finite convex cutter|ModelIO",
    "BLD-13|Model-Edge-Beveling/setModelEdgeBevelSegments.ck||Add multiple segments across a rounded bevel|ModelIO|Model-Edge-Beveling/setModelEdgeBevelRadius.ck||Set a bevel setback along neighboring edges|ModelIO|Model-Edge-Beveling/bevelModelInteriorEdge.ck||Replace a hard interior edge with a bevel strip|ModelIO",
    "BLD-14|Model-Solid-Boolean-Operations/subtractModelSolids.ck||Subtract an overlapping solid from the first mesh|ModelIO|Model-Solid-Boolean-Operations/intersectModelSolids.ck||Retain the volume shared by two overlapping solids|ModelIO|Model-Solid-Boolean-Operations/xorModelSolids.ck||Keep the volume covered by exactly one of two solids|ModelIO",
    "BLD-15|Model-Curves-and-Profile-Extrusion/sampleModelPolylineByDistance.ck||Sample a polyline by its cumulative length|ModelIO|Model-Curves-and-Profile-Extrusion/buildModelFromConcaveProfile.ck||Use a concave profile for a closed mesh|ModelIO|Model-Curves-and-Profile-Extrusion/sampleModelBezierCurve.ck||Sample a cubic Bézier curve in three dimensions|ModelIO",
    "BLD-16|Model-Surface-Generation/revolveModelProfile.ck||Sweep a profile through one complete turn|ModelIO|Model-Surface-Generation/loftModelProfileSections.ck||Join differently sized profile sections with a closed loft|ModelIO|Model-Surface-Generation/sampleModelNurbsSurface.ck||Build a mesh sampled from a rational control net|ModelIO",
    "BLD-17|Model-Implicit-Surfaces/extractModelImplicitSurface.ck||Extract a planar isosurface from a sampled scalar grid|ModelIO|Model-Implicit-Surfaces/setModelIsosurfaceThreshold.ck||Move an isosurface by changing the scalar threshold|ModelIO|Model-Implicit-Surfaces/fuseModelImplicitFields.ck||Sum two scalar sources before extracting one closed surface|ModelIO",
    "BLD-18|Model-Text-and-Glyph-Geometry/convertModelTextToCurves.ck||Retrieve the Bézier outline of a shaped glyph|VectorIO|Model-Text-and-Glyph-Geometry/triangulateModelTextContours.ck||Convert sampled glyph curves to a planar mesh|ModelIO / VectorIO|Model-Text-and-Glyph-Geometry/extrudeModelGlyphContours.ck||Extrude a letter outline with its interior opening|ModelIO / VectorIO",
    "BLD-19|Model-Mesh-Generation-Modifiers/screwModelProfile.ck||Sweep a profile through two turns with axial rise|ModelIO|Model-Mesh-Generation-Modifiers/skinModelBranchGraph.ck||Build closed volume around a graph of branches|ModelIO|Model-Mesh-Generation-Modifiers/arrayModelMeshWithStep.ck||Make three mesh copies at progressive X offsets|ModelIO",
    "BLD-20|Model-Mesh-Deformation-Modifiers/applySinusoidalWaveToModel.ck||Displace mesh height according to a traveling coordinate|ModelIO|Model-Mesh-Deformation-Modifiers/taperModelMeshAxially.ck||Vary radial scale along the Z axis|ModelIO|Model-Mesh-Deformation-Modifiers/stretchModelMeshAxially.ck||Double vertex distances along one axis|ModelIO",
    "BLD-21|Model-Mesh-Remeshing-and-Simplification/remeshModelWithVoxelSampling.ck||Reconstruct a closed mesh from sampled signed distances|ModelIO|Model-Mesh-Remeshing-and-Simplification/decimateModelByVertexClusters.ck||Reduce a mesh by consolidating nearby vertices in cells|ModelIO|Model-Mesh-Remeshing-and-Simplification/splitModelMeshHardEdges.ck||Disconnect the vertex fans across a sharp crease|ModelIO",
    "BLD-22|Model-Mesh-Attributes/computeModelWeightedVertexNormals.ck||Compare area and uniform weighting at an uneven crease|ModelIO|Model-Mesh-Attributes/transformModelUvAttribute.ck||Modify stored UV attributes using an affine matrix|ModelIO|Model-Mesh-Attributes/replaceModelSkinWeights.ck||Replace dense weights while retaining the existing bone pose|ModelIO",
    "BLD-23|Model-Procedural-Fields/defineModelProceduralFunction.ck||Evaluate a custom scalar function at each vertex|ModelProceduralField|Model-Procedural-Fields/sampleModelProceduralScalarField.ck||Sample a continuous scalar field across a mesh|ModelProceduralField|Model-Procedural-Fields/groupModelVerticesProcedurally.ck||Derive a group of affected vertices from a coordinate predicate|ModelProceduralField",
    "BLD-24|Model-Geometric-Distribution/spaceModelPlacementsWithPoissonDisk.ck||Sample placements with a minimum separation|ModelIO|Model-Geometric-Distribution/convertModelVerticesToPlacements.ck||Convert mesh vertices into a placement array|ModelIO|Model-Geometric-Distribution/placeModelMeshesOnPoints.ck||Materialize one mesh at each explicit point|ModelIO",
    "BLD-25|Model-Sculpting-Brushes/flattenLocalModelMesh.ck||Flatten a local region toward the brush plane|ModelIO|Model-Sculpting-Brushes/smoothLocalModelMesh.ck||Smooth a vertex toward its edge neighbors|ModelIO|Model-Sculpting-Brushes/inflateLocalModelMesh.ck||Inflate a mesh along its local vertex normals|ModelIO",
    "BLD-26|Model-Sculpting-Topology-and-Symmetry/voxelRemeshModelSculpture.ck||Remesh a sculpted closed surface with a voxel grid|ModelIO|Model-Sculpting-Topology-and-Symmetry/refineModelSculptTopologyLocally.ck||Refine edges that meet a sculpt brush region|ModelIO|Model-Sculpting-Topology-and-Symmetry/sculptModelAtHigherResolution.ck||Subdivide before applying a localized sculpt stroke|ModelIO",
    "BLD-27|Model-Sculpting-Masks/invertModelSculptProtection.ck||Swap protected and unprotected vertices|ModelSculptMask|Model-Sculpting-Masks/featherModelSculptMask.ck||Smooth vertex protection along mesh edges|ModelSculptMask|Model-Sculpting-Masks/defineModelVertexSculptMask.ck||Assign explicit protection to individual vertices|ModelSculptMask",
    "BLD-28|Model-Texture-and-Vertex-Painting/sampleModelTextureTexel.ck||Sample normalized color and alpha from a texture|ModelTexturePaint|Model-Texture-and-Vertex-Painting/cloneModelTexturePaint.ck||Clone a colored texel to another image position|ModelTexturePaint|Model-Texture-and-Vertex-Painting/assignModelMeshVertexColors.ck||Assign independent RGBA values to mesh vertices|ModelIO",
    "BLD-29|Model-Bone-Weight-Painting/normalizeModelBoneInfluences.ck||Normalize dense skin weights independently at each vertex|ModelIO|Model-Bone-Weight-Painting/paintModelBoneWeights.ck||Paint half influence for a selected bone|ModelWeightPaint|Model-Bone-Weight-Painting/featherModelWeightsAcrossEdges.ck||Smooth bone weights toward the neighboring vertices|ModelWeightPaint",
    "BLD-30|Model-Physically-Based-Materials/setModelMaterialMetallicity.ck||Assign a normalized metallic factor|ModelIO|Model-Physically-Based-Materials/setModelMaterialRoughness.ck||Assign a microfacet roughness factor|ModelIO|Model-Physically-Based-Materials/setModelMaterialBaseColor.ck||Assign linear RGB to a generated PBR material|ModelIO",
    "BLD-33|Model-Procedural-Textures/sampleModelCheckerTexture.ck||Sample alternating 3D checker cells|ModelIO|Model-Procedural-Textures/sampleModelGradientTexture.ck||Sample a scalar gradient at two positions|ModelIO|Model-Procedural-Textures/sampleModelBrickTexture.ck||Sample mortar and brick interior values|ModelIO",
    "BLD-34|Model-UV-Mapping/writeAndReadModelTextureCoordinates.ck||Store and retrieve UV coordinates in vertex order|ModelIO|Model-UV-Mapping/projectModelUvFromLocalCoordinates.ck||Derive planar UVs from local mesh coordinates|ModelUVLayout|Model-UV-Mapping/rotateModelTextureCoordinates.ck||Rotate UV coordinates before sampling a texture|ModelIO",
    "BLD-35|Model-Texture-Maps-and-Displacement/bindModelPbrNormalMap.ck||Upload a normal texture to an existing PBR material|ModelTextureMaps|Model-Texture-Maps-and-Displacement/bindModelPbrOcclusionMap.ck||Upload an ambient occlusion texture to a PBR material|ModelTextureMaps|Model-Texture-Maps-and-Displacement/deriveModelBumpNormalTexture.ck||Derive a tangent-space normal map from a raster height ramp|ModelTextureMaps",
    "BLD-37|Model-Scene-Lighting/setModelSceneAmbientLight.ck||Set the scene ambient light color|ChuGL|Model-Scene-Lighting/directModelSunLight.ck||Aim a directional light toward a target|ChuGL|Model-Scene-Lighting/configureModelSpotLight.ck||Configure the inner and outer angles of a spotlight|ChuGL",
    "BLD-38|Model-Cameras-and-Projection/configureModelPerspectiveCamera.ck||Set a camera field of view from film height and focal length|ModelSceneOptics|Model-Cameras-and-Projection/setModelCameraClipPlanes.ck||Set near and far clipping distances for a camera|ModelSceneOptics|Model-Cameras-and-Projection/compareModelCameraFocalLengths.ck||Compare the field of view of two focal lengths|ModelSceneOptics",
    "BLD-41|Model-Render-Passes/readModelWorldNormalPass.ck||Read a world-space normal from a float target|ModelSurfacePass",
    "BLD-42|Model-Texture-and-Lighting-Baking/bakeModelWorldNormalAtlas.ck||Bake world normals into an RGB UV atlas|ModelUVBake",
    "BLD-43|Model-Transform-Keyframes/interpolateModelTranslationKeys.ck||Interpolate translation at a chosen animation time|ModelCurveDriver|Model-Transform-Keyframes/insertModelTranslationKeyframe.ck||Insert an intermediate translation key|ModelCurveDriver|Model-Transform-Keyframes/removeModelTranslationKeyframe.ck||Remove an intermediate translation key|ModelCurveDriver",
    "BLD-44|Model-Animation-Curves/sampleModelAnimationNoise.ck||Sample continuous seeded noise for an animation channel|ModelCurveDriver|Model-Animation-Curves/extrapolateModelChannelWithSlope.ck||Compare slope extension and endpoint hold|ModelCurveDriver|Model-Animation-Curves/cycleModelAnimationCurve.ck||Compare wrapping and ping-pong curve repetition|ModelCurveDriver",
    "BLD-45|Model-Animation-Drivers/evaluateModelDriverExpression.ck||Derive one model parameter from another using ChucK|ModelCurveDriver|Model-Animation-Drivers/driveModelWithProceduralControl.ck||Map a procedural oscillator sample onto a transform axis|ModelCurveDriver|Model-Animation-Drivers/driveModelTranslationFromCurve.ck||Connect a scalar curve explicitly to a model axis|ModelCurveDriver",
    "BLD-46|Model-Skeletal-Animation-Clips/createModelBoneAnimationClip.ck||Create and sample a keyframed skeletal clip|ModelIO|Model-Skeletal-Animation-Clips/reuseModelAnimationClipIndependently.ck||Sample the same clip at two times on independent model snapshots|ModelIO|Model-Skeletal-Animation-Clips/storeModelAnimationInLibrary.ck||Store independent bone clips by name|ModelClipLibrary",
    "BLD-47|Model-Animation-Clip-Composition/loopModelSkeletalClip.ck||Wrap skeletal clip playback into its next repetition|ModelIO|Model-Animation-Clip-Composition/blendModelSkeletalClips.ck||Blend two compatible poses at an explicit weight|ModelIO|Model-Animation-Clip-Composition/overlapModelAnimationClips.ck||Evaluate an overlap on a timeline with a chosen blend weight|ModelClipSchedule",
    "BLD-48|Model-Skeletons-and-Rigging/parentModelSkeletonBones.ck||Connect a child bone to its parent|ModelIO|Model-Skeletons-and-Rigging/createGeneratedModelBones.ck||Create bones for a generated skinned mesh|ModelIO|Model-Skeletons-and-Rigging/associateModelMeshVerticesWithBones.ck||Assign distinct bone influences to the mesh vertices|ModelIO",
    "BLD-49|Model-Forward-and-Inverse-Kinematics/evaluateModelForwardKinematics.ck||Evaluate the chain tip after rotating the parent joint|ModelIO|Model-Forward-and-Inverse-Kinematics/solveModelSpatialInverseKinematics.ck||Move an end effector to a three-dimensional target|ModelIO|Model-Forward-and-Inverse-Kinematics/solveModelPlanarTwoLinkChain.ck||Solve a two-link planar chain with a chosen bend direction|ModelPlanarIK",
    "BLD-50|Model-Object-Constraints/orientModelObjectTowardTarget.ck||Orient an object toward a target using an up vector|ModelTransformConstraints|Model-Object-Constraints/constrainModelLocalScale.ck||Copy only local scale from a target|ModelTransformConstraints|Model-Object-Constraints/constrainModelLocalPosition.ck||Copy only local position from a target|ModelTransformConstraints",
    "BLD-51|Model-Shape-Keys-and-Morphing/morphModelMeshTowardShape.ck||Morph a mesh halfway toward a compatible shape|ModelShapeKeys|Model-Shape-Keys-and-Morphing/blendModelRelativeShapeKeys.ck||Combine independent relative shape deltas|ModelShapeKeys|Model-Shape-Keys-and-Morphing/shapeModelFacialExpression.ck||Drive a mouth corner with a synthetic facial shape key|ModelShapeKeys",
    "SCR-01|Text-Folio-Document-Management/createTextFolio.ck||Create Text Folio|TextFolioLayout|Text-Folio-Document-Management/duplicateTextFolio.ck||Duplicate Text Folio|TextFolioLayout",
    "SCR-02|Folio-Page-Management/insertFolioPage.ck||Insert Folio Page|TextFolioLayout|Folio-Page-Management/duplicateFolioPage.ck||Duplicate Folio Page|TextFolioLayout|Folio-Page-Management/removeFolioPage.ck||Remove Folio Page|TextFolioLayout",
    "SCR-03|Folio-Page-Size-and-Orientation/useFolioPaperFormat.ck||Use Folio Paper Format|TextFolioLayout|Folio-Page-Size-and-Orientation/orientFolioPaper.ck||Orient Folio Paper|TextFolioLayout|Folio-Page-Size-and-Orientation/setCustomFolioPaper.ck||Set Custom Folio Paper|TextFolioLayout",
    "SCR-04|Folio-Page-Presentation/renderSingleFolioPage.ck||Render Single Folio Page|TextFolioLayout|Folio-Page-Presentation/renderFacingFolioPages.ck||Render Facing Folio Pages|TextFolioLayout",
    "SCR-05|Folio-Page-Templates-and-Furniture/addFolioRunningHeader.ck||Add Folio Running Header|TextFolioLayout|Folio-Page-Templates-and-Furniture/addFolioRunningFooter.ck||Add Folio Running Footer|TextFolioLayout|Folio-Page-Templates-and-Furniture/applyFolioPageTemplate.ck||Apply Folio Page Template|TextFolioLayout",
    "SCR-06|Folio-Sections-and-Page-Labels/prefixFolioPageLabels.ck||Prefix Folio Page Labels|TextFolioLayout|Folio-Sections-and-Page-Labels/restartFolioPageNumbering.ck||Restart Folio Page Numbering|TextFolioLayout|Folio-Sections-and-Page-Labels/divideFolioIntoSections.ck||Divide Folio Into Sections|TextFolioLayout",
    "SCR-07|Folio-Layers/setFolioLayerOpacity.ck||Set Folio Layer Opacity|TextFolioLayout|Folio-Layers/makeFolioLayerNonprinting.ck||Make Folio Layer Nonprinting|TextFolioLayout|Folio-Layers/reorderFolioLayers.ck||Reorder Folio Layers|TextFolioLayout",
    "SCR-08|Folio-Frames-and-Geometry/attachFolioFrameContent.ck||Attach Folio Frame Content|TextFolioLayout|Folio-Frames-and-Geometry/rotateFolioFrame.ck||Rotate Folio Frame|TextFolioLayout|Folio-Frames-and-Geometry/shapeFolioFrame.ck||Shape Folio Frame|TextFolioLayout",
    "SCR-09|Folio-Raster-and-Vector-Images/attachFolioRasterImage.ck||Attach Folio Raster Image|TextFolioLayout|Folio-Raster-and-Vector-Images/attachFolioVectorImage.ck||Attach Folio Vector Image|TextFolioLayout",
    "SCR-10|Folio-Margins-and-Frame-Padding/indentFolioParagraph.ck||Indent Folio Paragraph|TextFolioLayout|Folio-Margins-and-Frame-Padding/padFolioTextFrame.ck||Pad Folio Text Frame|TextFolioLayout|Folio-Margins-and-Frame-Padding/spaceFolioFrameContents.ck||Space Folio Frame Contents|TextFolioLayout",
    "SCR-11|Folio-Text-Columns/setFolioColumnCount.ck||Set Folio Column Count|TextIO|Folio-Text-Columns/spaceFolioColumns.ck||Space Folio Columns|TextIO|Folio-Text-Columns/sizeFolioColumns.ck||Size Folio Columns|TextIO",
    "SCR-12|Folio-Geometry-and-Baseline-Grids/makeFolioGeometryGrid.ck||Make Folio Geometry Grid|MediaGeometry|Folio-Geometry-and-Baseline-Grids/makeFolioTypeGrid.ck||Make Folio Type Grid|TextFolioLayout|Folio-Geometry-and-Baseline-Grids/snapFolioTextBaselines.ck||Snap Folio Text Baselines|TextIO",
    "SCR-13|Folio-Guides-and-Snapping/alignFolioObjectToGuide.ck||Align Folio Object To Guide|MediaGeometry|Folio-Guides-and-Snapping/snapFolioCoordinate.ck||Snap Folio Coordinate|MediaGeometry|Folio-Guides-and-Snapping/placeFolioGuide.ck||Place Folio Guide|MediaGeometry",
    "SCR-14|Folio-Alignment-and-Distribution/centerFolioObject.ck||Center Folio Object|MediaGeometry|Folio-Alignment-and-Distribution/distributeFolioObjects.ck||Distribute Folio Objects|MediaGeometry|Folio-Alignment-and-Distribution/rightAlignFolioObject.ck||Right Align Folio Object|MediaGeometry",
    "SCR-15|Folio-Frame-and-Image-Fitting/fitFolioFrameToImage.ck||Fit Folio Frame To Image|TextIO|Folio-Frame-and-Image-Fitting/fitFolioImageToFrame.ck||Fit Folio Image To Frame|TextIO",
    "SCR-16|Folio-Font-Management/selectFolioFontFamily.ck||Select Folio Font Family|TextIO|Folio-Font-Management/styleFolioFontVariant.ck||Style Folio Font Variant|TextIO|Folio-Font-Management/listFolioFontFamilies.ck||List Folio Font Families|TextIO",
    "SCR-17|Folio-Font-Metrics/measureFolioFontAscent.ck||Measure Folio Font Ascent|TextIO|Folio-Font-Metrics/measureFolioFontDescent.ck||Measure Folio Font Descent|TextIO|Folio-Font-Metrics/measureFolioTextHeight.ck||Measure Folio Text Height|TextIO",
    "SCR-18|Folio-Character-and-Line-Spacing/setFolioLineSpacing.ck||Set Folio Line Spacing|TextIO|Folio-Character-and-Line-Spacing/trackFolioLetters.ck||Track Folio Letters|TextIO|Folio-Character-and-Line-Spacing/spaceFolioWords.ck||Space Folio Words|TextIO",
    "SCR-19|Folio-Glyph-Shaping/shapeFolioLigatures.ck||Shape Folio Ligatures|TextIO|Folio-Glyph-Shaping/shapeFolioSmallCaps.ck||Shape Folio Small Caps|TextIO|Folio-Glyph-Shaping/shapeFolioAlternateGlyphs.ck||Shape Folio Alternate Glyphs|TextIO",
    "SCR-20|Folio-Text-Decorations/lowerFolioSubscript.ck||Lower Folio Subscript|TextIO|Folio-Text-Decorations/raiseFolioSuperscript.ck||Raise Folio Superscript|TextIO|Folio-Text-Decorations/shadowFolioGlyphs.ck||Shadow Folio Glyphs|TextIO",
    "SCR-21|Folio-Paragraph-Formatting/alignFolioParagraph.ck||Align Folio Paragraph|TextIO|Folio-Paragraph-Formatting/justifyFolioParagraph.ck||Justify Folio Paragraph|TextIO|Folio-Paragraph-Formatting/indentFolioFirstLine.ck||Indent Folio First Line|TextIO",
    "SCR-22|Folio-Text-Hyphenation/breakFolioWordAtSoftHyphen.ck||Break Folio Word At Soft Hyphen|TextIO",
    "SCR-23|Folio-Multilingual-Text/renderFolioUnicodeText.ck||Render Folio Unicode Text|TextIO|Folio-Multilingual-Text/shapeFolioComplexScript.ck||Shape Folio Complex Script|TextIO|Folio-Multilingual-Text/renderFolioBidirectionalText.ck||Render Folio Bidirectional Text|TextIO",
    "SCR-24|Folio-Text-Flow/continueTextInFolioFrame.ck||Continue Text In Folio Frame|TextIO|Folio-Text-Flow/continueTextOnFolioPage.ck||Continue Text On Folio Page|TextIO",
    "SCR-25|Folio-Text-Overflow/detectFolioTextOverflow.ck||Detect Folio Text Overflow|TextIO|Folio-Text-Overflow/recoverFolioFlowSpace.ck||Recover Folio Flow Space|TextIO",
    "SCR-26|Folio-Contour-Text-Wrapping/wrapFolioTextAroundPolygon.ck||Wrap Folio Text Around Polygon|TextIO",
    "SCR-27|Folio-Character-Styles/reuseFolioCharacterStyle.ck||Reuse Folio Character Style|TextIO",
    "SCR-28|Folio-Paragraph-Styles/inheritFolioParagraphStyle.ck||Inherit Folio Paragraph Style|TextIO|Folio-Paragraph-Styles/composeFolioParagraphStyle.ck||Compose Folio Paragraph Style|TextIO|Folio-Paragraph-Styles/updateManyFolioParagraphs.ck||Update Many Folio Paragraphs|TextIO",
    "SCR-29|Folio-Lists-and-Drop-Caps/bulletFolioListItems.ck||Bullet Folio List Items|TextIO|Folio-Lists-and-Drop-Caps/numberFolioListItems.ck||Number Folio List Items|TextIO|Folio-Lists-and-Drop-Caps/enlargeFolioInitial.ck||Enlarge Folio Initial|TextIO",
    "SCR-30|Folio-Footnotes-and-Endnotes/assembleFolioEndnotes.ck||Assemble Folio Endnotes|TextFolioNotes|Folio-Footnotes-and-Endnotes/placeFolioFootnotes.ck||Place Folio Footnotes|TextFolioNotes|Folio-Footnotes-and-Endnotes/renumberFolioNoteMarkers.ck||Renumber Folio Note Markers|TextFolioNotes",
    "SCR-31|Folio-Table-Structure/countFolioTableRows.ck||Count Folio Table Rows|TextFolioImage|Folio-Table-Structure/countFolioTableColumns.ck||Count Folio Table Columns|TextFolioImage|Folio-Table-Structure/editFolioTableCell.ck||Edit Folio Table Cell|TextFolioImage",
    "SCR-32|Folio-Table-Sizing/weightFolioTableColumns.ck||Weight Folio Table Columns|TextFolioImage|Folio-Table-Sizing/setFolioTableRowHeight.ck||Set Folio Table Row Height|TextFolioImage|Folio-Table-Sizing/distributeFolioTableCells.ck||Distribute Folio Table Cells|TextFolioImage",
    "SCR-33|Folio-Table-Cell-Spans/splitFolioTableCell.ck||Split Folio Table Cell|TextFolioImage|Folio-Table-Cell-Spans/spanFolioTableRows.ck||Span Folio Table Rows|TextFolioImage|Folio-Table-Cell-Spans/spanFolioTableColumns.ck||Span Folio Table Columns|TextFolioImage",
    "SCR-34|Folio-Table-Cell-Formatting/padFolioTableCell.ck||Pad Folio Table Cell|TextFolioImage|Folio-Table-Cell-Formatting/backgroundFolioTableCell.ck||Background Folio Table Cell|TextFolioImage|Folio-Table-Cell-Formatting/alignFolioTableCell.ck||Align Folio Table Cell|TextFolioImage",
    "SCR-35|Folio-Table-Text/copyFolioFlowIntoCell.ck||Copy Folio Flow Into Cell|TextFolioImage|Folio-Table-Text/styleFolioTableText.ck||Style Folio Table Text|TextFolioImage",
    "SCR-36|Folio-Reusable-Table-Styles/reuseFolioTableSettings.ck||Reuse Folio Table Settings|TextFolioImage|Folio-Reusable-Table-Styles/reuseFolioCellSettings.ck||Reuse Folio Cell Settings|TextFolioImage",
    "SCR-44|Folio-Image-Linking-and-Embedding/embedFolioImage.ck||Embed Folio Image|TextFolioImage",
    "SCR-45|Folio-Image-Positioning-and-Cropping/cropFolioImageCopy.ck||Crop Folio Image Copy|TextFolioImage|Folio-Image-Positioning-and-Cropping/centerFolioImageWithinFrame.ck||Center Folio Image Within Frame|TextFolioImage|Folio-Image-Positioning-and-Cropping/scaleFolioImageToFrame.ck||Scale Folio Image To Frame|TextFolioImage",
    "SCR-47|Folio-Image-Clipping-and-Masks/setFolioImageFrameShape.ck||Set Folio Image Frame Shape|TextFolioImage|Folio-Image-Clipping-and-Masks/maskFolioImageAlpha.ck||Mask Folio Image Alpha|TextFolioImage|Folio-Image-Clipping-and-Masks/clipFolioImageToVectorPath.ck||Clip Folio Image To Vector Path|TextFolioImage",
    "SCR-50|Folio-RGB-and-HSV-Colors/convertFolioHsvToRgb.ck||Convert Folio Hsv To Rgb|TextFolioImage|Folio-RGB-and-HSV-Colors/packFolioRgbColor.ck||Pack Folio Rgb Color|TextFolioImage",
    "SCR-51|Folio-CMYK-Colors/representFolioCmyk.ck||Represent Folio Cmyk|TextFolioPalette|Folio-CMYK-Colors/convertFolioCmykToRgb.ck||Convert Folio Cmyk To Rgb|TextFolioPalette",
    "SCR-52|Folio-Spot-Colors/nameFolioSpotSwatch.ck||Name Folio Spot Swatch|TextFolioPalette",
    "SCR-56|Folio-Color-Swatches/resolveFolioNamedColor.ck||Resolve Folio Named Color|TextFolioPalette|Folio-Color-Swatches/manageFolioSwatches.ck||Manage Folio Swatches|TextFolioPalette|Folio-Color-Swatches/reuseFolioSwatches.ck||Reuse Folio Swatches|TextFolioPalette / FolioGraphics",
    "SCR-64|Folio-PDF-Export/exportCompletePdf.ck|%result.pdf|Export Complete Pdf|TextIO",
    "SCR-66|PDF-Font-Embedding-and-Outlines/embedPdfFont.ck|%result.pdf|Embed Pdf Font|TextIO",
    "SCR-67|PDF-Compression-and-Image-Settings/compressPdfStreams.ck|%result.pdf|Compress Pdf Streams|TextIO",
    "SCR-68|PDF-Bookmarks-and-Links/bookmarkPdfPages.ck|%result.pdf|Bookmark Pdf Pages|TextIO",
    "SCR-71|Folio-Contents-and-Subject-Index/buildFolioContents.ck||Build Folio Contents|TextFolioIndex|Folio-Contents-and-Subject-Index/buildFolioSubjectIndex.ck||Build Folio Subject Index|TextFolioIndex",
    "SCR-72|Folio-Numbering-and-References/numberFolioPages.ck||Number Folio Pages|TextIO|Folio-Numbering-and-References/numberFolioSections.ck||Number Folio Sections|TextIO|Folio-Numbering-and-References/updateFolioPageReference.ck||Update Folio Page Reference|TextFolioIndex",
    "SCR-73|Folio-Barcodes-and-QR-Codes/drawQrCode.ck|%result.svg|Draw Qr Code|FolioCode",
    "SCR-76|Folio-Charts-and-Diagrams/drawFolioBarChart.ck|%result.svg|Draw Folio Bar Chart|FolioGraphics",
    "SCR-83|Folio-Reusable-Compositions/reuseFolioComposition.ck||Reuse Folio Composition|FolioBatch / TextFolioLayout",
    "SCR-84|Folio-Reusable-Palette-Colors/reuseFolioPaletteColor.ck||Reuse Folio Palette Color|TextFolioPalette",
    "SCR-85|Folio-Structured-Data-Generation/makeFolioFromStructuredRows.ck||Make Folio From Structured Rows|FolioBatch",
    "SCR-86|Folio-Batch-Export/exportFolioBatch.ck|%result.pdf:%other.pdf|Export Folio Batch|FolioBatch",
    "SCR-87|Folio-Backup-and-Recovery/backupNativeFolio.ck|%result.ckfolio:%other.ckfolio|Backup Native Folio|FolioBatch",
    "SCR-88|Folio-Structure-and-Resource-Validation/checkFolioStructure.ck||Check Folio Structure|FolioBatch",
    "KDN-01|Video-Project-Management/createVideoProject.ck||Create Video Project|VideoTimeline|Video-Project-Management/duplicateVideoProject.ck||Duplicate Video Project|VideoTimeline",
    "KDN-02|Video-Profile-Configuration/setVideoProfileResolution.ck||Set Video Profile Resolution|VideoTimeline|Video-Profile-Configuration/setVideoPixelAspectRatio.ck||Set Video Pixel Aspect Ratio|VideoTimeline|Video-Profile-Configuration/useRationalVideoFrameRate.ck||Use Rational Video Frame Rate|VideoTimeline",
    "KDN-03|Video-Timeline-Media-Assets/addVideoTimelineAudioAsset.ck||Add Video Timeline Audio Asset|VideoTimeline|Video-Timeline-Media-Assets/addVideoTimelineStill.ck||Add Video Timeline Still|VideoTimeline|Video-Timeline-Media-Assets/generateVideoTimelineGraphic.ck||Generate Video Timeline Graphic|VideoTimeline",
    "KDN-04|Video-Source-Organization-and-Metadata/organizeVideoTimelineSources.ck||Organize Video Timeline Sources|VideoTimeline|Video-Source-Organization-and-Metadata/useStableVideoSourceIds.ck||Use Stable Video Source Ids|VideoTimeline",
    "KDN-05|Video-Source-Reuse-and-Compounds/reuseVideoTimelineSource.ck||Reuse Video Timeline Source|VideoTimeline|Video-Source-Reuse-and-Compounds/saveVideoIntervalAsCompound.ck||Save Video Interval As Compound|VideoTimeline",
    "KDN-06|Video-Proxy-Workflows/generateVideoTimelineProxy.ck||Generate Video Timeline Proxy|VideoTimeline|Video-Proxy-Workflows/useVideoTimelineProxy.ck||Use Video Timeline Proxy|VideoTimeline",
    "KDN-07|Video-Timeline-Assembly-and-Duration/convertVideoFramesToTime.ck||Convert Video Frames To Time|VideoTimeline|Video-Timeline-Assembly-and-Duration/assembleVideoTimeline.ck||Assemble Video Timeline|VideoTimeline|Video-Timeline-Assembly-and-Duration/placeVideoTimelineInterval.ck||Place Video Timeline Interval|VideoTimeline",
    "KDN-08|Video-Timeline-Visual-Tracks/addVideoTimelineTrack.ck||Add Video Timeline Track|VideoTimeline|Video-Timeline-Visual-Tracks/hideVideoTimelineTrack.ck||Hide Video Timeline Track|VideoTimeline|Video-Timeline-Visual-Tracks/reorderVideoTimelineTracks.ck||Reorder Video Timeline Tracks|VideoTimeline",
    "KDN-09|Video-Timeline-Audio-Tracks/createVideoTimelineAudioTrack.ck||Create Video Timeline Audio Track|VideoTimeline|Video-Timeline-Audio-Tracks/reorderVideoTimelineAudioTracks.ck||Reorder Video Timeline Audio Tracks|VideoTimeline|Video-Timeline-Audio-Tracks/mixVideoTimelineAudioTracks.ck||Mix Video Timeline Audio Tracks|VideoTimeline",
    "KDN-10|Video-Timeline-Region-Placement/positionVideoTimelineRegion.ck||Position Video Timeline Region|VideoTimeline|Video-Timeline-Region-Placement/measureVideoTimelineRegion.ck||Measure Video Timeline Region|VideoTimeline|Video-Timeline-Region-Placement/offsetVideoTimelineRegionSource.ck||Offset Video Timeline Region Source|VideoTimeline",
    "KDN-11|Independent-Video-Timelines/keepVideoTimelinesIndependent.ck||Keep Video Timelines Independent|VideoTimelineEdit",
    "KDN-12|Nested-Video-Timelines/nestVideoTimeline.ck||Nest Video Timeline|VideoTimelineEdit",
    "KDN-13|Linked-Video-and-Audio-Editing/moveLinkedVideoAndAudio.ck||Move Linked Video And Audio|VideoTimelineEdit",
    "KDN-14|Video-Timeline-Markers/markVideoTimelinePoint.ck||Mark Video Timeline Point|VideoTimelineEdit|Video-Timeline-Markers/categorizeVideoTimelineMarker.ck||Categorize Video Timeline Marker|VideoTimelineEdit|Video-Timeline-Markers/markVideoTimelineRange.ck||Mark Video Timeline Range|VideoTimelineEdit",
    "KDN-15|Video-Timeline-Region-Editing/duplicateVideoTimelineRegion.ck||Duplicate Video Timeline Region|VideoTimelineEdit|Video-Timeline-Region-Editing/removeVideoTimelineRegion.ck||Remove Video Timeline Region|VideoTimelineEdit|Video-Timeline-Region-Editing/cutVideoTimelineRegion.ck||Cut Video Timeline Region|VideoTimelineEdit",
    "KDN-16|Video-Trim-Points/changeVideoSourceInPoint.ck||Change Video Source In Point|VideoTimelineEdit|Video-Trim-Points/changeVideoSourceOutPoint.ck||Change Video Source Out Point|VideoTimelineEdit",
    "KDN-17|Video-Ripple-Editing/rippleDeleteVideoFrames.ck||Ripple Delete Video Frames|VideoTimelineEdit",
    "KDN-18|Video-Rolling-Edit/rollVideoEditPoint.ck||Roll Video Edit Point|VideoTimelineEdit",
    "KDN-19|Video-Slip-Edit/slipVideoSourceWindow.ck||Slip Video Source Window|VideoTimelineEdit",
    "KDN-20|Video-Insert-and-Overwrite-Editing/insertVideoFramesIntoRegion.ck||Insert Video Frames Into Region|VideoTimelineEdit|Video-Insert-and-Overwrite-Editing/overwriteVideoFramesWithinRegion.ck||Overwrite Video Frames Within Region|VideoTimelineEdit",
    "KDN-21|Video-Audio-Extraction-and-Replacement/extractTimelineAudioFromVideo.ck|$source.mkv:%result.wav|Extract Timeline Audio From Video|VideoIO / AudioIO",
    "KDN-22|Video-Multicamera-Editing/synchronizeVideoCameraOrigins.ck||Synchronize Video Camera Origins|VideoTimelineSync|Video-Multicamera-Editing/selectVideoCameraOverTime.ck||Select Video Camera Over Time|VideoTimelineSync",
    "KDN-23|Video-Camera-Synchronization/alignCamerasByAudio.ck||Align Cameras By Audio|VideoTimelineSync",
    "KDN-24|Video-Playback-Speed/speedUpVideo.ck||Speed Up Video|VideoTimelineRetime|Video-Playback-Speed/slowDownVideo.ck||Slow Down Video|VideoTimelineRetime",
    "KDN-25|Video-Reversal/reverseVideoFrames.ck||Reverse Video Frames|VideoTimelineRetime",
    "KDN-26|Video-Time-Remapping/remapVideoTimeWithKeyframes.ck||Remap Video Time With Keyframes|VideoTimelineRetime",
    "KDN-27|Video-Freeze-Frames/freezeVideoFrame.ck||Freeze Video Frame|VideoTimelineRetime",
    "KDN-28|Video-Frame-Rate-Conversion/convertVideoSourceFrameRate.ck||Convert Video Source Frame Rate|VideoTimelineRetime",
    "KDN-29|Video-Frame-Blending-and-Holding/blendAdjacentVideoFrames.ck||Blend Adjacent Video Frames|VideoTimelineRetime|Video-Frame-Blending-and-Holding/holdSourceVideoFrames.ck||Hold Source Video Frames|VideoTimelineRetime",
    "KDN-30|Video-Audio-Time-Stretching/stretchVideoAudioAtFixedPitch.ck||Stretch Video Audio At Fixed Pitch|VideoTimelineRetime",
    "KDN-31|Video-Fades-and-Crossfades/crossfadeVideoFrames.ck||Crossfade Video Frames|VideoTimelineComposite|Video-Fades-and-Crossfades/fadeInVideoSource.ck||Fade In Video Source|VideoTimelineComposite|Video-Fades-and-Crossfades/fadeOutVideoSource.ck||Fade Out Video Source|VideoTimelineComposite",
    "KDN-32|Video-Wipe-Transitions/wipeVideoLinearly.ck||Wipe Video Linearly|VideoTimelineComposite|Video-Wipe-Transitions/wipeVideoRadially.ck||Wipe Video Radially|VideoTimelineComposite|Video-Wipe-Transitions/wipeVideoWithDiamond.ck||Wipe Video With Diamond|VideoTimelineComposite",
    "KDN-33|Video-Mask-Transitions/mapTwoVideoFramesToMeshes.ck||Map Two Video Frames To Meshes|VideoTextureComposite|Video-Mask-Transitions/blendVideoWithGrayscaleMask.ck||Blend Video With Grayscale Mask|VideoTimelineComposite|Video-Mask-Transitions/transitionVideoByLuminance.ck||Transition Video By Luminance|VideoTimelineComposite",
    "KDN-34|Video-Transparency-and-Alpha-Blending/overlayTranslucentVideo.ck||Overlay Translucent Video|VideoTimelineComposite|Video-Transparency-and-Alpha-Blending/crossfadeTransparentVideo.ck||Crossfade Transparent Video|VideoTimelineComposite",
    "KDN-35|Video-Composite-Blend-Modes/screenVideoFrames.ck||Screen Video Frames|VideoTimelineComposite|Video-Composite-Blend-Modes/multiplyVideoFrames.ck||Multiply Video Frames|VideoTimelineComposite|Video-Composite-Blend-Modes/blendVideoByAddition.ck||Blend Video By Addition|VideoTimelineComposite",
    "KDN-36|Video-Overlay-Placement/positionVideoOverlay.ck||Position Video Overlay|VideoTimelineComposite|Video-Overlay-Placement/resizeVideoOverlaySource.ck||Resize Video Overlay Source|VideoTimelineComposite",
    "KDN-37|Video-Animated-Transforms/zoomVideoFrame.ck||Zoom Video Frame|VideoTimelineComposite|Video-Animated-Transforms/rotateVideoFrame.ck||Rotate Video Frame|VideoTimelineComposite|Video-Animated-Transforms/translateVideoFrame.ck||Translate Video Frame|VideoTimelineComposite",
    "KDN-38|Video-Track-Compositing/associateVideoTransitionSources.ck||Associate Video Transition Sources|VideoTimelineComposite|Video-Track-Compositing/compositeOverlappingVideoTracks.ck||Composite Overlapping Video Tracks|VideoTimelineComposite|Video-Track-Compositing/orderVideoCompositeTracks.ck||Order Video Composite Tracks|VideoTimelineComposite",
    "KDN-39|Video-Exposure-Contrast-and-Levels/brightenVideoFrame.ck||Brighten Video Frame|VideoFrameComposite|Video-Exposure-Contrast-and-Levels/changeVideoFrameGamma.ck||Change Video Frame Gamma|VideoFrameComposite|Video-Exposure-Contrast-and-Levels/changeVideoFrameContrast.ck||Change Video Frame Contrast|VideoFrameComposite",
    "KDN-40|Video-White-Balance-and-Temperature/tintVideoFrame.ck||Tint Video Frame|VideoFrameComposite|Video-White-Balance-and-Temperature/warmVideoFrame.ck||Warm Video Frame|VideoFrameComposite|Video-White-Balance-and-Temperature/balanceVideoFrameWhite.ck||Balance Video Frame White|VideoFrameComposite",
    "KDN-41|Video-Hue-and-Saturation/desaturateVideoFrame.ck||Desaturate Video Frame|VideoFrameEffects|Video-Hue-and-Saturation/saturateVideoFrame.ck||Saturate Video Frame|VideoFrameEffects|Video-Hue-and-Saturation/rotateVideoFrameHue.ck||Rotate Video Frame Hue|VideoFrameEffects",
    "KDN-42|Video-Color-Curves/applyVideoRgbCurve.ck||Apply Video Rgb Curve|VideoFrameEffects|Video-Color-Curves/applyVideoChannelCurves.ck||Apply Video Channel Curves|VideoFrameEffects",
    "KDN-43|Video-Lift-Gamma-Gain/liftVideoShadows.ck||Lift Video Shadows|VideoFrameEffects|Video-Lift-Gamma-Gain/liftVideoMidtones.ck||Lift Video Midtones|VideoFrameEffects|Video-Lift-Gamma-Gain/liftVideoHighlights.ck||Lift Video Highlights|VideoFrameEffects",
    "KDN-44|Video-Color-Lookup-Tables/applyVideoLookupTable.ck||Apply Video Lookup Table|VideoFrameEffects|Video-Color-Lookup-Tables/applyMaskedVideo3dLut.ck||Apply Masked Video3d Lut|VideoFrameEffects",
    "KDN-45|Video-Selective-Color-Correction/correctVideoColorWithMask.ck||Correct Video Color With Mask|VideoFrameEffects|Video-Selective-Color-Correction/replaceVideoColorRange.ck||Replace Video Color Range|VideoFrameEffects",
    "KDN-46|Video-Color-Space-Conversion/convertVideoColorComponents.ck||Convert Video Color Components|VideoFrameEffects|Video-Color-Space-Conversion/convertVideoTransferCurve.ck||Convert Video Transfer Curve|VideoFrameEffects|Video-Color-Space-Conversion/convertVideoSdrProfile.ck||Convert Video Sdr Profile|VideoFrameEffects",
    "KDN-47|Video-Blur-and-Smoothing/blurVideoGaussian.ck||Blur Video Gaussian|VideoFrameEffects|Video-Blur-and-Smoothing/filterVideoMedian.ck||Filter Video Median|VideoFrameEffects|Video-Blur-and-Smoothing/blurVideoDirectionally.ck||Blur Video Directionally|VideoFrameEffects",
    "KDN-48|Video-Sharpening-and-Detail/sharpenVideoFrame.ck||Sharpen Video Frame|VideoFrameEffects|Video-Sharpening-and-Detail/applyVideoUnsharpMask.ck||Apply Video Unsharp Mask|VideoFrameEffects|Video-Sharpening-and-Detail/extractVideoHighFrequencyDetail.ck||Extract Video High Frequency Detail|VideoFrameEffects",
    "KDN-49|Video-Noise-and-Grain/addVideoGrain.ck||Add Video Grain|VideoFrameEffects|Video-Noise-and-Grain/addVideoRandomNoise.ck||Add Video Random Noise|VideoFrameEffects|Video-Noise-and-Grain/denoiseVideoFrame.ck||Denoise Video Frame|VideoFrameEffects",
    "KDN-50|Video-Optical-Effects/offsetVideoColorChannels.ck||Offset Video Color Channels|VideoFrameEffects|Video-Optical-Effects/addVideoLensFlare.ck||Add Video Lens Flare|VideoFrameEffects|Video-Optical-Effects/vignetteVideoFrame.ck||Vignette Video Frame|VideoFrameEffects",
    "KDN-51|Video-Geometric-Transforms/scaleVideoAroundCenter.ck||Scale Video Around Center|VideoFrameHistory / VideoFrameMotion|Video-Geometric-Transforms/rotateVideoAroundCenter.ck||Rotate Video Around Center|VideoFrameHistory / VideoFrameMotion|Video-Geometric-Transforms/translateVideoWithOffsets.ck||Translate Video With Offsets|VideoFrameHistory / VideoFrameMotion",
    "KDN-52|Video-Geometric-Deformations/displaceVideoFramePixels.ck||Displace Video Frame Pixels|VideoFrameHistory / VideoFrameMotion|Video-Geometric-Deformations/waveVideoFrame.ck||Wave Video Frame|VideoFrameHistory / VideoFrameMotion|Video-Geometric-Deformations/deformVideoFrame.ck||Deform Video Frame|VideoFrameHistory / VideoFrameMotion",
    "KDN-53|Video-Artistic-Effects/posterizeVideoFrame.ck||Posterize Video Frame|VideoFrameHistory / VideoFrameMotion|Video-Artistic-Effects/detectVideoFrameEdges.ck||Detect Video Frame Edges|VideoFrameHistory / VideoFrameMotion|Video-Artistic-Effects/cartoonVideoFrame.ck||Cartoon Video Frame|VideoFrameHistory / VideoFrameMotion",
    "KDN-54|Video-Temporal-Frame-Effects/strobeVideoFrames.ck||Strobe Video Frames|VideoFrameHistory / VideoFrameMotion|Video-Temporal-Frame-Effects/trailVideoFrames.ck||Trail Video Frames|VideoFrameHistory / VideoFrameMotion|Video-Temporal-Frame-Effects/persistVideoFrames.ck||Persist Video Frames|VideoFrameHistory / VideoFrameMotion",
    "KDN-55|Video-Stabilization-and-Restoration/deflickerVideoFrames.ck||Deflicker Video Frames|VideoFrameHistory / VideoFrameMotion|Video-Stabilization-and-Restoration/reconstructVideoScanlines.ck||Reconstruct Video Scanlines|VideoFrameHistory / VideoFrameMotion|Video-Stabilization-and-Restoration/stabilizeVideoTranslation.ck||Stabilize Video Translation|VideoFrameHistory / VideoFrameMotion",
    "KDN-57|Video-Chroma-Keying/keyVideoGreenScreen.ck||Key Video Green Screen|VideoFrameHistory / VideoFrameMotion",
    "KDN-58|Video-Luminance-Keying/keyVideoByLuminance.ck||Key Video By Luminance|VideoFrameHistory / VideoFrameMotion",
    "KDN-59|Video-Shape-Masks/maskVideoWithCustomCoverage.ck||Mask Video With Custom Coverage|VideoFrameHistory / VideoFrameMotion|Video-Shape-Masks/maskVideoWithEllipse.ck||Mask Video With Ellipse|VideoFrameHistory / VideoFrameMotion|Video-Shape-Masks/maskVideoWithRectangle.ck||Mask Video With Rectangle|VideoFrameHistory / VideoFrameMotion",
    "KDN-60|Video-Animated-Mattes/animateVectorVideoMatte.ck|$progress.curve|Animate Vector Video Matte|VideoFrameHistory / VideoFrameMotion",
    "KDN-61|Video-Motion-Detection-and-Tracking/detectVideoRegionMotion.ck||Detect Video Region Motion|VideoFrameHistory / VideoFrameMotion|Video-Motion-Detection-and-Tracking/trackVideoRegionAcrossFrames.ck||Track Video Region Across Frames|VideoFrameHistory / VideoFrameMotion",
    "KDN-63|Video-Masked-Effects/limitVideoEffectToMask.ck||Limit Video Effect To Mask|VideoCaptionCue / VideoTimelineSync",
    "KDN-64|Video-Titles-and-Typography/formatVideoTitleText.ck||Format Video Title Text|VideoCaptionCue / VideoTimelineSync|Video-Titles-and-Typography/renderVideoTitleText.ck||Render Video Title Text|VideoCaptionCue / VideoTimelineSync|Video-Titles-and-Typography/chooseVideoTitleFont.ck||Choose Video Title Font|VideoCaptionCue / VideoTimelineSync",
    "KDN-65|Video-Title-Graphic-Styles/addVideoTitleShape.ck||Add Video Title Shape|VideoCaptionCue / VideoTimelineSync|Video-Title-Graphic-Styles/addVideoTitleBackground.ck||Add Video Title Background|VideoCaptionCue / VideoTimelineSync|Video-Title-Graphic-Styles/shadowVideoTitleGraphic.ck||Shadow Video Title Graphic|VideoCaptionCue / VideoTimelineSync",
    "KDN-66|Video-Title-Animation/fadeVideoTitleOverlay.ck||Fade Video Title Overlay|VideoCaptionCue / VideoTimelineSync|Video-Title-Animation/transformVideoTitleOverTime.ck||Transform Video Title Over Time|VideoCaptionCue / VideoTimelineSync|Video-Title-Animation/animateVideoTitleOpacityCurve.ck||Animate Video Title Opacity Curve|VideoCaptionCue / VideoTimelineSync",
    "KDN-68|Video-Caption-Layout-and-Timing/positionVideoCaptionCue.ck||Position Video Caption Cue|VideoCaptionCue / VideoTimelineSync|Video-Caption-Layout-and-Timing/styleVideoCaptionText.ck||Style Video Caption Text|VideoCaptionCue / VideoTimelineSync|Video-Caption-Layout-and-Timing/renderVideoCaptionText.ck||Render Video Caption Text|VideoCaptionCue / VideoTimelineSync",
    "KDN-69|Video-Subtitle-File-Exchange/readVideoSrtCaption.ck|$captions.srt|Read Video Srt Caption|SubtitleIO / VideoIO",
    "KDN-74|Video-Test-Pattern-Generation/generateUniformVideoFrame.ck||Generate Uniform Video Frame|VideoCaptionCue / VideoTimelineSync|Video-Test-Pattern-Generation/generateVideoColorBars.ck||Generate Video Color Bars|VideoCaptionCue / VideoTimelineSync|Video-Test-Pattern-Generation/generateSeededVideoNoise.ck||Generate Seeded Video Noise|VideoCaptionCue / VideoTimelineSync",
    "KDN-75|Video-Timecode-and-Counters/formatVideoFrameCounter.ck||Format Video Frame Counter|VideoCaptionCue / VideoTimelineSync|Video-Timecode-and-Counters/formatVideoCountdown.ck||Format Video Countdown|VideoCaptionCue / VideoTimelineSync|Video-Timecode-and-Counters/formatVideoDropFrameTimecode.ck||Format Video Drop Frame Timecode|VideoCaptionCue / VideoTimelineSync",
    "KDN-77|Video-Audio-Gain-and-Fades/fadeVideoAudio.ck||Fade Video Audio|AudioWaveDynamics|Video-Audio-Gain-and-Fades/setVideoAudioGain.ck||Set Video Audio Gain|AudioWaveDynamics|Video-Audio-Gain-and-Fades/normalizeVideoAudio.ck||Normalize Video Audio|AudioWaveDynamics",
    "KDN-78|Video-Audio-Dynamics/gateVideoAudio.ck||Gate Video Audio|AudioWaveDynamics|Video-Audio-Dynamics/limitVideoAudio.ck||Limit Video Audio|AudioWaveDynamics|Video-Audio-Dynamics/compressVideoAudio.ck||Compress Video Audio|AudioWaveDynamics",
    "KDN-79|Video-Audio-Equalization-and-Filtering/filterVideoSoundtrack.ck||Filter Video Soundtrack|AudioWaveEqualizer|Video-Audio-Equalization-and-Filtering/equalizeVideoSoundtrack.ck||Equalize Video Soundtrack|AudioWaveEqualizer",
    "KDN-80|Video-Audio-Delay-and-Modulation/echoVideoSoundtrack.ck||Echo Video Soundtrack|AudioWaveEffects|Video-Audio-Delay-and-Modulation/reverbVideoSoundtrack.ck||Reverb Video Soundtrack|AudioWaveEffects|Video-Audio-Delay-and-Modulation/delayVideoSoundtrack.ck||Delay Video Soundtrack|AudioWaveEffects",
    "KDN-81|Video-Audio-Spatialization/balanceVideoSoundtrack.ck||Balance Video Soundtrack|AudioWaveSpatial|Video-Audio-Spatialization/setVideoStereoWidth.ck||Set Video Stereo Width|AudioWaveSpatial|Video-Audio-Spatialization/panVideoSoundtrack.ck||Pan Video Soundtrack|AudioWaveSpatial",
    "KDN-82|Video-Audio-Channel-Mapping/remapVideoAudioChannels.ck||Remap Video Audio Channels|AudioWaveSpatial|Video-Audio-Channel-Mapping/extractVideoAudioChannel.ck||Extract Video Audio Channel|AudioWaveSpatial|Video-Audio-Channel-Mapping/convertVideoAudioChannelCount.ck||Convert Video Audio Channel Count|AudioWaveSpatial",
    "KDN-83|Video-Timeline-Export/exportEntireVideoTimeline.ck|%result.mkv|Export Entire Video Timeline|VideoTimelineExport",
    "KDN-84|Video-Sequence-Batch-Rendering/exportIndependentVideoSequences.ck|%result.mkv:%other.mkv|Export Independent Video Sequences|VideoTimelineExport",
    "KDN-85|Video-Encoding-Format-and-Quality/chooseVideoCodec.ck|$source.mkv:%result.mp4|Choose Video Codec|VideoIO",
    "KDN-86|Video-Encoder-Configuration/setVideoEncoderThreads.ck|$source.mkv:%result.mp4|Set Video Encoder Threads|VideoIO",
    "KDN-87|Video-Audio-and-Subtitle-Export/exportSeparateVideoAudio.ck|%result.wav|Export Separate Video Audio|AudioIO",
    "KDN-88|Video-Frame-Export/exportVideoFrames.ck|%frame|Export Video Frames|VideoTimelineExport",
    "KDN-90|Video-Effect-Chains/chainVideoEffects.ck||Chain video effects|VideoFrameChain|Video-Effect-Chains/bypassVideoChain.ck||Bypass video chain|VideoFrameChain|Video-Effect-Chains/toggleVideoEffect.ck||Toggle video effect|VideoFrameChain",
    "KDN-91|Video-Effect-Keyframes/interpolateVideoEffectParameter.ck||Interpolate Video Effect Parameter|KeyframeIO|Video-Effect-Keyframes/keyframeVideoEffect.ck||Keyframe video effect|VideoFrameChain",
    "KDN-93|Video-Frame-Caching/cacheProcessedVideoFrame.ck||Cache Processed Video Frame|VideoFrameChain|Video-Frame-Caching/reuseCachedVideoFrame.ck||Reuse Cached Video Frame|VideoFrameChain",
    "KDN-94|Video-File-Backup/backupVideoFile.ck|$source.mkv:%result.mkv|Backup Video File|MediaAnalysis",
    "KDN-95|Video-Render-Jobs-and-Batch-Transcoding/queueVideoRenders.ck|%result.mkv:%other.mkv|Queue Video Renders|VideoTimelineBatch",
    "ARD-01|Media-Timeline-Session-Creation-and-Duplication/createMediaTimelineSession.ck||Create Media Timeline Session|MediaTimelineSession|Media-Timeline-Session-Creation-and-Duplication/copyMediaTimelineSession.ck||Copy Media Timeline Session|MediaTimelineSession",
    "ARD-02|Media-Session-Configuration/configureMediaSessionSampleRate.ck||Configure Media Session Sample Rate|MediaTimelineSession|Media-Session-Configuration/configureMediaSessionChannels.ck||Configure Media Session Channels|MediaTimelineSession|Media-Session-Configuration/configureMediaSessionTempo.ck||Configure Media Session Tempo|MediaTimelineSession",
    "ARD-03|Media-Session-Snapshots-and-Restoration/restoreMediaSessionSnapshot.ck||Restore Media Session Snapshot|MediaTimelineSession|Media-Session-Snapshots-and-Restoration/snapshotMediaSession.ck||Snapshot Media Session|MediaTimelineSession",
    "ARD-05|Media-Session-Source-Management/registerMediaSessionAudioSource.ck||Register Media Session Audio Source|MediaTimelineSession|Media-Session-Source-Management/registerMediaSessionMidiSource.ck||Register Media Session Midi Source|MediaTimelineSession|Media-Session-Source-Management/referenceMediaSessionSource.ck||Reference Media Session Source|MediaTimelineSession",
    "ARD-06|Media-Session-Metadata/inspectMediaSessionTitle.ck|$report.json|Inspect Media Session Title|ChucK",
    "ARD-07|Media-Asset-Archives-and-Backup/checkTransferredMediaAsset.ck|$source.wav:$copy.wav|Check Transferred Media Asset|AudioWaveMeter",
    "ARD-08|Media-Timeline-Tracks/addMediaMidiTrack.ck||Add Media Midi Track|MediaTimelineSession|Media-Timeline-Tracks/addMediaMonoTrack.ck||Add Media Mono Track|MediaTimelineSession|Media-Timeline-Tracks/addMediaAudioTrack.ck||Add Media Audio Track|MediaTimelineSession",
    "ARD-09|Media-Timeline-Region-Placement/setMediaRegionDuration.ck||Set Media Region Duration|MediaTimelineSession|Media-Timeline-Region-Placement/positionMediaRegion.ck||Position Media Region|MediaTimelineSession|Media-Timeline-Region-Placement/placeMediaAudioRegion.ck||Place Media Audio Region|MediaTimelineSession",
    "ARD-10|Media-Playlists/copyMediaPlaylist.ck||Copy Media Playlist|MediaTimelineSession|Media-Playlists/editAlternateMediaPlaylist.ck||Edit Alternate Media Playlist|MediaTimelineSession|Media-Playlists/switchMediaPlaylists.ck||Switch Media Playlists|MediaTimelineSession",
    "ARD-11|Media-Region-Editing/deleteMediaRegion.ck||Delete Media Region|MediaTimelineSession|Media-Region-Editing/trimMediaRegion.ck||Trim Media Region|MediaTimelineSession|Media-Region-Editing/splitMediaRegion.ck||Split Media Region|MediaTimelineSession",
    "ARD-12|Media-Ripple-Editing/rippleDeleteMediaInterval.ck||Ripple Delete Media Interval|MediaTimelineSession",
    "ARD-13|Media-Region-Overlap-and-Mixing/overlapMediaRegions.ck||Overlap Media Regions|MediaTimelineRender|Media-Region-Overlap-and-Mixing/mixOverlappingMediaRegions.ck||Mix Overlapping Media Regions|MediaTimelineRender|Media-Region-Overlap-and-Mixing/setMediaRegionOpacity.ck||Set Media Region Opacity|MediaTimelineRender",
    "ARD-14|Media-Region-Processing-and-Envelopes/fadeMediaRegionIn.ck||Fade Media Region In|MediaTimelineRender|Media-Region-Processing-and-Envelopes/setMediaRegionGain.ck||Set Media Region Gain|MediaTimelineRender|Media-Region-Processing-and-Envelopes/automateMediaRegionEnvelope.ck||Automate Media Region Envelope|MediaTimelineRender",
    "ARD-15|Media-Region-Grouping/groupMediaRegions.ck||Group Media Regions|MediaTimelineSession|Media-Region-Grouping/ungroupMediaRegions.ck||Ungroup Media Regions|MediaTimelineSession",
    "ARD-16|Timeline-Audio-and-MIDI-Recording/placeCapturedMidi.ck||Place captured midi|MediaTimelineTakes|Timeline-Audio-and-MIDI-Recording/recordTimelineAudio.ck||Record timeline audio|MediaTimelineTakes|Timeline-Audio-and-MIDI-Recording/recordTimelineTracks.ck||Record timeline tracks|MediaTimelineTakes",
    "ARD-17|Audio-Punch-Recording/punchOutAudio.ck||Punch out audio|MediaTimelineTakes|Audio-Punch-Recording/punchInAudio.ck||Punch in audio|MediaTimelineTakes",
    "ARD-18|Audio-Loop-Recording-and-Alternate-Takes/cycleAudioRecording.ck||Cycle audio recording|MediaTimelineTakes|Audio-Loop-Recording-and-Alternate-Takes/selectAlternateTake.ck||Select alternate take|MediaTimelineTakes",
    "ARD-19|Audio-Take-Comping/compAudioTakes.ck||Comp audio takes|MediaTimelineTakes",
    "ARD-20|Timeline-Capture-Scheduling-and-Triggers/gateTimelineCapture.ck||Gate timeline capture|MediaTimelineTakes|Timeline-Capture-Scheduling-and-Triggers/triggerTimelineCapture.ck||Trigger timeline capture|MediaTimelineTakes|Timeline-Capture-Scheduling-and-Triggers/scheduleTimelineCapture.ck||Schedule timeline capture|MediaTimelineTakes",
    "ARD-21|Timeline-Input-Monitoring/monitorDryInput.ck||Monitor dry input|MediaTimelineMonitor|Timeline-Input-Monitoring/monitorProcessedInput.ck||Monitor processed input|MediaTimelineMonitor|Timeline-Input-Monitoring/monitorRecordedTake.ck||Monitor recorded take|MediaTimelineMonitor",
    "ARD-22|Mixer-Input-Capture/captureRawMixerInput.ck||Capture Raw Mixer Input|MediaTimelineMixer / MediaMixerGroup|Mixer-Input-Capture/captureProcessedMixerInput.ck||Capture Processed Mixer Input|MediaTimelineMixer / MediaMixerGroup",
    "ARD-23|Audio-and-MIDI-Patch-Routing/patchSoftwareMidiPort.ck||Patch Software Midi Port|MediaMidiPatch|Audio-and-MIDI-Patch-Routing/routeHostAudioThroughMixer.ck||Route Host Audio Through Mixer|MediaTimelineMixer / MediaMixerGroup|Audio-and-MIDI-Patch-Routing/repatchMixerConnection.ck||Repatch Mixer Connection|MediaTimelineMixer / MediaMixerGroup",
    "ARD-24|Mixer-Bus-Routing/routeMixerMasterBus.ck||Route Mixer Master Bus|MediaTimelineMixer / MediaMixerGroup|Mixer-Bus-Routing/routeMixerMonitorBus.ck||Route Mixer Monitor Bus|MediaTimelineMixer / MediaMixerGroup|Mixer-Bus-Routing/routeMixerSubgroupBus.ck||Route Mixer Subgroup Bus|MediaTimelineMixer / MediaMixerGroup",
    "ARD-25|Mixer-Source-Fanout-and-Summing/routeOneMixerSourceToOneBus.ck||Route One Mixer Source To One Bus|MediaTimelineMixer / MediaMixerGroup|Mixer-Source-Fanout-and-Summing/sumManyMixerSources.ck||Sum Many Mixer Sources|MediaTimelineMixer / MediaMixerGroup|Mixer-Source-Fanout-and-Summing/fanOutMixerSource.ck||Fan Out Mixer Source|MediaTimelineMixer / MediaMixerGroup",
    "ARD-26|Mixer-Sends-and-Returns/returnMixerAuxToMaster.ck||Return Mixer Aux To Master|MediaTimelineMixer / MediaMixerGroup|Mixer-Sends-and-Returns/routeParallelMixerPaths.ck||Route Parallel Mixer Paths|MediaTimelineMixer / MediaMixerGroup|Mixer-Sends-and-Returns/sendMixerSignalPreFader.ck||Send Mixer Signal Pre Fader|MediaTimelineMixer / MediaMixerGroup",
    "ARD-27|Mixer-Track-Groups/muteMixerGroup.ck||Mute Mixer Group|MediaTimelineMixer / MediaMixerGroup|Mixer-Track-Groups/changeMixerGroupGain.ck||Change Mixer Group Gain|MediaTimelineMixer / MediaMixerGroup|Mixer-Track-Groups/soloMixerGroup.ck||Solo Mixer Group|MediaTimelineMixer / MediaMixerGroup",
    "ARD-28|Mixer-VCA-Control/multiplyMixerFaderByVca.ck||Multiply Mixer Fader By Vca|MediaTimelineMixer / MediaMixerGroup",
    "ARD-29|Mixer-Stereo-Panning-and-Width/panMonoMixerTrack.ck||Pan Mono Mixer Track|MediaTimelineMixer / MediaMixerGroup|Mixer-Stereo-Panning-and-Width/setMixerStereoWidth.ck||Set Mixer Stereo Width|MediaTimelineMixer / MediaMixerGroup|Mixer-Stereo-Panning-and-Width/balanceStereoMixerTrack.ck||Balance Stereo Mixer Track|MediaTimelineMixer / MediaMixerGroup",
    "ARD-30|Mixer-Monitoring-and-Foldback/buildIndependentMixerOutputs.ck||Build Independent Mixer Outputs|MediaTimelineMixer / MediaMixerGroup|Mixer-Monitoring-and-Foldback/buildPreFaderFoldbackMix.ck||Build Pre Fader Foldback Mix|MediaTimelineMixer / MediaMixerGroup|Mixer-Monitoring-and-Foldback/listenToMixerAfterFader.ck||Listen To Mixer After Fader|MediaTimelineMixer / MediaMixerGroup",
    "ARD-31|Mixer-Automation-Point-Editing/insertMixerAutomationPoints.ck||Insert Mixer Automation Points|MediaTimelineMixer / MediaMixerGroup|Mixer-Automation-Point-Editing/reorderMixerAutomationPoints.ck||Reorder Mixer Automation Points|MediaTimelineMixer / MediaMixerGroup|Mixer-Automation-Point-Editing/editMixerAutomationValue.ck||Edit Mixer Automation Value|MediaTimelineMixer / MediaMixerGroup",
    "ARD-32|Mixer-Automation-Interpolation-and-Time/stepAutomationValues.ck||Step Automation Values|MediaAutomationLane|Mixer-Automation-Interpolation-and-Time/interpolateAutomationContinuously.ck||Interpolate Automation Continuously|MediaAutomationLane|Mixer-Automation-Interpolation-and-Time/mapAutomationSessionTime.ck||Map Automation Session Time|MediaAutomationLane",
    "ARD-33|Automation-Lane-Management/writeAutomationLaneKey.ck||Write Automation Lane Key|MediaAutomationLane|Automation-Lane-Management/readAutomationLane.ck||Read Automation Lane|MediaAutomationLane|Automation-Lane-Management/replaceAutomationLaneKey.ck||Replace Automation Lane Key|MediaAutomationLane",
    "ARD-34|Mixer-Parameter-Automation/automateMixerMute.ck||Automate Mixer Mute|MediaAutomationLane / MediaTimelineMixer|Mixer-Parameter-Automation/automateMixerGain.ck||Automate Mixer Gain|MediaAutomationLane / MediaTimelineMixer|Mixer-Parameter-Automation/automateMixerPan.ck||Automate Mixer Pan|MediaAutomationLane / MediaTimelineMixer",
    "ARD-35|MIDI-Controller-Automation/automateMidiProgramChange.ck||Automate Midi Program Change|MediaAutomationLane|MIDI-Controller-Automation/automateMidiController.ck||Automate Midi Controller|MediaAutomationLane|MIDI-Controller-Automation/automateMidiAftertouch.ck||Automate Midi Aftertouch|MediaAutomationLane",
    "ARD-36|Mixer-Scenes/captureMixerScene.ck||Capture Mixer Scene|MediaAutomationLane / MediaTimelineMixer|Mixer-Scenes/recallMixerScene.ck||Recall Mixer Scene|MediaAutomationLane / MediaTimelineMixer",
    "ARD-37|MIDI-Note-Editing/moveMidiNoteOnset.ck||Move Midi Note Onset|MidiFileIO|MIDI-Note-Editing/resizeMidiNoteDuration.ck||Resize Midi Note Duration|MidiFileIO|MIDI-Note-Editing/editMidiNoteVelocity.ck||Edit Midi Note Velocity|MidiFileIO",
    "ARD-38|MIDI-Event-Editing/removeMidiTrackEvent.ck||Remove Midi Track Event|MidiFileIO|MIDI-Event-Editing/duplicateMidiTrackEvent.ck||Duplicate Midi Track Event|MidiFileIO|MIDI-Event-Editing/insertMidiTrackEvent.ck||Insert Midi Track Event|MidiFileIO",
    "ARD-39|MIDI-Quantization-and-Swing/quantizeMidiNoteGrid.ck||Quantize Midi Note Grid|MidiFileIO|MIDI-Quantization-and-Swing/applyMidiQuantizeSwing.ck||Apply Midi Quantize Swing|MidiFileIO|MIDI-Quantization-and-Swing/quantizeMidiWithPartialStrength.ck||Quantize Midi With Partial Strength|MidiFileIO",
    "ARD-40|MIDI-Note-Transposition/transposeMidiByOctave.ck||Transpose Midi By Octave|MidiFileIO|MIDI-Note-Transposition/transposeMidiBySemitones.ck||Transpose Midi By Semitones|MidiFileIO|MIDI-Note-Transposition/transposeSelectedMidiNotes.ck||Transpose Selected Midi Notes|MidiFileIO",
    "ARD-41|MIDI-Note-Articulation-and-Splitting/overlapMidiArticulation.ck||Overlap Midi Articulation|MidiFileIO|MIDI-Note-Articulation-and-Splitting/joinMidiArticulationLegato.ck||Join Midi Articulation Legato|MidiFileIO|MIDI-Note-Articulation-and-Splitting/splitMidiNoteAtTick.ck||Split Midi Note At Tick|MidiFileIO",
    "ARD-42|MIDI-Chords/insertMidiChord.ck||Insert Midi Chord|MediaMidiScale / MidiFileIO|MIDI-Chords/buildMidiChordFromScale.ck||Build Midi Chord From Scale|MediaMidiScale / MidiFileIO|MIDI-Chords/editMidiChordAsGroup.ck||Edit Midi Chord As Group|MediaMidiScale / MidiFileIO",
    "ARD-43|MIDI-Note-Group-Editing/resizeMidiNoteGroup.ck||Resize Midi Note Group|MidiFileIO|MIDI-Note-Group-Editing/shiftMidiNoteGroup.ck||Shift Midi Note Group|MidiFileIO|MIDI-Note-Group-Editing/changeMidiGroupVelocity.ck||Change Midi Group Velocity|MidiFileIO",
    "ARD-44|MIDI-Scales-and-Tuning/tuneMidiQuarterTone.ck||Tune Midi Quarter Tone|MediaMidiScale|MIDI-Scales-and-Tuning/convertMidiTuningFrequency.ck||Convert Midi Tuning Frequency|MediaMidiScale|MIDI-Scales-and-Tuning/chooseMidiScaleNotes.ck||Choose Midi Scale Notes|MediaMidiScale",
    "ARD-45|MIDI-Instrument-Banks-and-Programs/selectMidiInstrumentProgram.ck||Select Midi Instrument Program|MidiFileIO|MIDI-Instrument-Banks-and-Programs/selectMidiInstrumentBank.ck||Select Midi Instrument Bank|MidiFileIO",
    "ARD-46|MIDI-Regions-and-Channel-Isolation/duplicateLinkedMidiRegion.ck||Duplicate Linked Midi Region|MediaTimelineSession|MIDI-Regions-and-Channel-Isolation/duplicateIndependentMidiRegion.ck||Duplicate Independent Midi Region|MediaTimelineSession|MIDI-Regions-and-Channel-Isolation/isolateMidiChannelFromRegion.ck||Isolate Midi Channel From Region|MediaTimelineSession",
    "ARD-47|MIDI-Tempo-Changes/setMidiInitialTempo.ck||Set Midi Initial Tempo|MediaMusicalTime / MidiFileIO|MIDI-Tempo-Changes/changeMidiTempoAtTick.ck||Change Midi Tempo At Tick|MediaMusicalTime / MidiFileIO|MIDI-Tempo-Changes/rampMidiTempoOverTicks.ck||Ramp Midi Tempo Over Ticks|MediaMusicalTime / MidiFileIO",
    "ARD-48|MIDI-Meter-and-Time-Signatures/setMidiTimeSignature.ck||Set Midi Time Signature|MediaMusicalTime / MidiFileIO|MIDI-Meter-and-Time-Signatures/readMidiMeterChanges.ck||Read Midi Meter Changes|MediaMusicalTime / MidiFileIO|MIDI-Meter-and-Time-Signatures/resolveMidiFractionalBeat.ck||Resolve Midi Fractional Beat|MediaMusicalTime / MidiFileIO",
    "ARD-49|Musical-Time-Conversion/mapMidiTicksToSamples.ck||Map Midi Ticks To Samples|MediaMusicalTime / MidiFileIO|Musical-Time-Conversion/mapVideoFramesToMidiTicks.ck||Map Video Frames To Midi Ticks|MediaMusicalTime / MidiFileIO|Musical-Time-Conversion/mapMidiTicksToBeats.ck||Map Midi Ticks To Beats|MediaMusicalTime / MidiFileIO",
    "ARD-50|Absolute-and-Musical-Time-Anchoring/anchorMediaToAbsoluteSeconds.ck||Anchor Media To Absolute Seconds|MediaMusicalTime / MidiFileIO|Absolute-and-Musical-Time-Anchoring/anchorMediaToMusicalTicks.ck||Anchor Media To Musical Ticks|MediaMusicalTime / MidiFileIO",
    "ARD-51|Metronome-and-Beat-Subdivision/accentMediaMetronomeDownbeat.ck||Accent Media Metronome Downbeat|MediaMusicalTime / MidiFileIO|Metronome-and-Beat-Subdivision/configureMediaMetronome.ck||Configure Media Metronome|MediaMusicalTime / MidiFileIO|Metronome-and-Beat-Subdivision/subdivideMediaMetronomeBeats.ck||Subdivide Media Metronome Beats|MediaMusicalTime / MidiFileIO",
    "ARD-52|Media-Synchronization-Protocols/encodeMediaMachineCommand.ck||Encode Media Machine Command|MediaTimecode / MediaClipLauncher|Media-Synchronization-Protocols/decodeMediaMidiTimecode.ck||Decode Media Midi Timecode|MediaTimecode / MediaClipLauncher|Media-Synchronization-Protocols/roundTripMediaLtc.ck||Round Trip Media Ltc|MediaTimecode / MediaClipLauncher",
    "ARD-53|Media-Latency-Compensation/alignMediaSignalPaths.ck||Align Media Signal Paths|AudioWaveRecording / AudioPathAlignment|Media-Latency-Compensation/compensateRecordedMediaOffset.ck||Compensate Recorded Media Offset|AudioWaveRecording / AudioPathAlignment",
    "ARD-54|Reusable-Audio-and-MIDI-Clips/bindReusableMidiClipCue.ck||Bind Reusable Midi Clip Cue|MediaClipLauncher|Reusable-Audio-and-MIDI-Clips/bindReusableAudioClipCue.ck||Bind Reusable Audio Clip Cue|MediaClipLauncher",
    "ARD-55|Clip-and-Scene-Launching/launchSingleMediaClip.ck||Launch Single Media Clip|MediaClipLauncher|Clip-and-Scene-Launching/launchSynchronizedMediaScene.ck||Launch Synchronized Media Scene|MediaClipLauncher",
    "ARD-56|Quantized-Clip-Launching/launchClipOnNextBar.ck||Launch Clip On Next Bar|MediaClipLauncher|Quantized-Clip-Launching/launchClipOnNextBeat.ck||Launch Clip On Next Beat|MediaClipLauncher|Quantized-Clip-Launching/launchClipOnBeatSubdivision.ck||Launch Clip On Beat Subdivision|MediaClipLauncher",
    "ARD-57|Clip-Follow-Actions/stopMediaClipFollow.ck||Stop Media Clip Follow|MediaClipLauncher|Clip-Follow-Actions/chooseWeightedMediaClipFollow.ck||Choose Weighted Media Clip Follow|MediaClipLauncher|Clip-Follow-Actions/repeatLaunchedMediaCues.ck||Repeat Launched Media Cues|MediaClipLauncher",
    "ARD-58|Clip-Time-Fitting-and-Arrangement/fitMediaCueToMusicalTime.ck||Fit Media Cue To Musical Time|MediaClipLauncher|Clip-Time-Fitting-and-Arrangement/placeMediaSceneIntoLinearPlaylists.ck||Place Media Scene Into Linear Playlists|MediaClipLauncher|Clip-Time-Fitting-and-Arrangement/preservePitchWhenFittingMediaCue.ck||Preserve Pitch When Fitting Media Cue|MediaClipLauncher",
    "ARD-59|Audio-Peak-and-Level-Metering/measureAudioSamplePeak.ck||Measure Audio Sample Peak|AudioWaveMeter / AudioWaveLevels|Audio-Peak-and-Level-Metering/measureAudioRmsLevel.ck||Measure Audio Rms Level|AudioWaveMeter / AudioWaveLevels|Audio-Peak-and-Level-Metering/readAudioPpmMeter.ck||Read Audio Ppm Meter|AudioWaveMeter / AudioWaveLevels",
    "ARD-60|Audio-Loudness-Metering/measureIntegratedAudioLoudness.ck||Measure Integrated Audio Loudness|AudioWaveLevels|Audio-Loudness-Metering/measureAudioLoudnessRange.ck||Measure Audio Loudness Range|AudioWaveLevels|Audio-Loudness-Metering/measureShortTermAudioLoudness.ck||Measure Short Term Audio Loudness|AudioWaveLevels",
    "ARD-61|Media-Audio-Spectral-Analysis/analyzeMediaAudioFft.ck||Analyze Media Audio Fft|AudioWaveMeter / AudioWaveLevels|Media-Audio-Spectral-Analysis/exportMediaAudioSpectrogram.ck||Export Media Audio Spectrogram|AudioWaveMeter / AudioWaveLevels|Media-Audio-Spectral-Analysis/compareMediaAudioSignals.ck||Compare Media Audio Signals|AudioWaveMeter / AudioWaveLevels",
    "ARD-62|Media-Audio-Attack-and-Rhythm-Analysis/findMediaAudioAttacks.ck||Find Media Audio Attacks|AudioWaveAudit|Media-Audio-Attack-and-Rhythm-Analysis/segmentMediaAudioRhythm.ck||Segment Media Audio Rhythm|AudioWaveAudit",
    "ARD-63|Media-Audio-Normalization/normalizeMediaSamplePeak.ck||Normalize Media Sample Peak|AudioWaveMastering|Media-Audio-Normalization/normalizeMediaTruePeak.ck||Normalize Media True Peak|AudioWaveMastering|Media-Audio-Normalization/normalizeMediaIntegratedLoudness.ck||Normalize Media Integrated Loudness|AudioWaveMastering",
    "ARD-64|Media-Audio-Measurement-and-Verification/auditMediaAudioStatistics.ck||Audit Media Audio Statistics|AudioWaveAudit",
    "ARD-65|Video-Association-with-Media-Sessions/bindVideoToMediaSession.ck|$source.mkv|Bind Video To Media Session|MediaTimelineVideo / AudioWaveAudit",
    "ARD-66|Media-Session-Video-Audio-Extraction/extractMediaVideoAudio.ck|$source.mkv:%result.wav|Extract Media Video Audio|MediaTimelineVideo / AudioWaveAudit",
    "ARD-67|Frame-Aligned-Audio-and-MIDI-Rendering/renderMidiAtVideoSessionTempo.ck||Render Midi At Video Session Tempo|MediaTimelineVideo / AudioWaveAudit",
    "ARD-68|Video-Dubbing-and-Soundtrack-Replacement/overlayMediaVideoSoundtracks.ck|$source.mkv:%result.mkv|Overlay Media Video Soundtracks|MediaTimelineVideo / AudioWaveAudit",
    "ARD-69|Media-Timeline-Soundtrack-Multiplexing/muxMediaTimelineFinalSoundtrack.ck|$source.mkv:$source.wav:%result.mkv|Mux Media Timeline Final Soundtrack|MediaTimelineVideo / AudioWaveAudit",
    "ARD-70|Media-Timeline-Playback-and-Offline-Mixing/mixMediaTimelineOffline.ck||Mix Media Timeline Offline|MediaTimelineVideo / AudioWaveAudit|Media-Timeline-Playback-and-Offline-Mixing/playMediaTimelineInRealTime.ck||Play Media Timeline In Real Time|MediaTimelineVideo / AudioWaveAudit",
    "ARD-71|Media-Timeline-Stem-Export/captureMediaBusStem.ck||Capture Media Bus Stem|MediaTimelineStems|Media-Timeline-Stem-Export/captureMediaGroupStem.ck||Capture Media Group Stem|MediaTimelineStems|Media-Timeline-Stem-Export/captureMediaTrackStem.ck||Capture Media Track Stem|MediaTimelineStems",
    "ARD-72|Media-Timeline-Audio-Export-Settings/ditherTimelineAudioExport.ck|%result.wav|Dither Timeline Audio Export|AudioIO",
    "ARD-73|Media-Timeline-Region-and-Range-Export/exportTimelineRegion.ck|%result.wav|Export Timeline Region|MediaTimelineExchange",
    "ARD-74|Timeline-Audio-and-MIDI-Import/importTimelineAudioAndMidi.ck|$source.wav:$source.mid|Import Timeline Audio And Midi|MediaTimelineExchange",
    "ARD-76|Programmable-Media-Session-Control/editMediaSessionProgrammatically.ck||Edit Media Session Programmatically|MediaTimelineControl|Programmable-Media-Session-Control/notifyScheduledMediaSessionEdit.ck||Notify Scheduled Media Session Edit|MediaTimelineControl|Programmable-Media-Session-Control/applyAtomicMediaSessionBatch.ck||Apply Atomic Media Session Batch|MediaTimelineControl",
    "AUD-01|Wave-Audio-Project-Management/createAudioWaveProject.ck||Create Audio Wave Project|AudioWaveProject|Wave-Audio-Project-Management/duplicateAudioWaveProject.ck||Duplicate Audio Wave Project|AudioWaveProject",
    "AUD-02|Wave-Audio-Tracks/addMonoWaveTrack.ck||Add Mono Wave Track|AudioWaveProject|Wave-Audio-Tracks/addStereoWaveTrack.ck||Add Stereo Wave Track|AudioWaveProject|Wave-Audio-Tracks/addMultipleWaveTracks.ck||Add Multiple Wave Tracks|AudioWaveProject",
    "AUD-03|Wave-Audio-Clips/nameWaveClip.ck||Name Wave Clip|AudioWaveProject|Wave-Audio-Clips/positionWaveClip.ck||Position Wave Clip|AudioWaveProject|Wave-Audio-Clips/measureWaveClipDuration.ck||Measure Wave Clip Duration|AudioWaveProject",
    "AUD-04|Wave-Sample-Access-and-Editing/accessWaveSample.ck||Access Wave Sample|AudioWaveEdit / AudioWaveSamples|Wave-Sample-Access-and-Editing/writeWaveSample.ck||Write Wave Sample|AudioWaveEdit / AudioWaveSamples|Wave-Sample-Access-and-Editing/replaceWaveSamples.ck||Replace Wave Samples|AudioWaveEdit / AudioWaveSamples",
    "AUD-05|Wave-Audio-Channel-Conversion/convertWaveStereoToMono.ck||Convert Wave Stereo To Mono|AudioWaveChannels|Wave-Audio-Channel-Conversion/reverseWaveChannelOrder.ck||Reverse Wave Channel Order|AudioWaveChannels|Wave-Audio-Channel-Conversion/convertWaveMonoToStereo.ck||Convert Wave Mono To Stereo|AudioWaveChannels",
    "AUD-06|Wave-Time-and-Frequency-Selection/selectWaveTimeInterval.ck||Select Wave Time Interval|AudioWaveProject / AudioWaveSamples|Wave-Time-and-Frequency-Selection/selectWaveFrequencyBins.ck||Select Wave Frequency Bins|AudioWaveProject / AudioWaveSamples|Wave-Time-and-Frequency-Selection/selectWaveTrackGroup.ck||Select Wave Track Group|AudioWaveProject / AudioWaveSamples",
    "AUD-07|Wave-Sample-Interval-Editing/insertWaveSamples.ck||Insert Wave Samples|AudioWaveEdit|Wave-Sample-Interval-Editing/duplicateWaveSamples.ck||Duplicate Wave Samples|AudioWaveEdit|Wave-Sample-Interval-Editing/deleteWaveSamples.ck||Delete Wave Samples|AudioWaveEdit",
    "AUD-08|Wave-Clip-Splitting-and-Joining/appendWaveSamplesAsContinuation.ck||Append Wave Samples As Continuation|AudioWaveProject|Wave-Clip-Splitting-and-Joining/extractIndependentWaveInterval.ck||Extract Independent Wave Interval|AudioWaveProject|Wave-Clip-Splitting-and-Joining/splitWaveClip.ck||Split Wave Clip|AudioWaveProject",
    "AUD-09|Wave-Silence-Editing/insertWaveSilence.ck||Insert Wave Silence|AudioWaveEdit|Wave-Silence-Editing/replaceWaveWithSilence.ck||Replace Wave With Silence|AudioWaveEdit|Wave-Silence-Editing/removeWaveSilence.ck||Remove Wave Silence|AudioWaveEdit",
    "AUD-10|Wave-Clip-Alignment-and-Spacing/moveWaveClipInTime.ck||Move Wave Clip In Time|AudioWaveProject|Wave-Clip-Alignment-and-Spacing/alignWaveClipsRelatively.ck||Align Wave Clips Relatively|AudioWaveProject|Wave-Clip-Alignment-and-Spacing/distributeWaveClipsWithGap.ck||Distribute Wave Clips With Gap|AudioWaveProject",
    "AUD-11|Wave-Audio-Mixing/sumWaveTracks.ck||Sum Wave Tracks|AudioWaveMix|Wave-Audio-Mixing/mixWaveProjectToMono.ck||Mix Wave Project To Mono|AudioWaveMix|Wave-Audio-Mixing/renderWaveMixToBuffer.ck||Render Wave Mix To Buffer|AudioWaveMix",
    "AUD-12|Wave-Amplitude-Envelopes/interpolateWaveEnvelope.ck||Interpolate Wave Envelope|AudioWaveMix|Wave-Amplitude-Envelopes/addWaveEnvelopeControlPoints.ck||Add Wave Envelope Control Points|AudioWaveMix|Wave-Amplitude-Envelopes/applyWaveAmplitudeEnvelope.ck||Apply Wave Amplitude Envelope|AudioWaveMix",
    "AUD-13|Periodic-Waveform-Generation/generateWaveSine.ck||Generate Wave Sine|AudioWaveGenerator|Periodic-Waveform-Generation/generateWaveSquare.ck||Generate Wave Square|AudioWaveGenerator|Periodic-Waveform-Generation/generateWaveSawtooth.ck||Generate Wave Sawtooth|AudioWaveGenerator",
    "AUD-14|Audio-Noise-Generation/generateWavePinkNoise.ck||Generate Wave Pink Noise|AudioWaveGenerator|Audio-Noise-Generation/generateWaveBrownNoise.ck||Generate Wave Brown Noise|AudioWaveGenerator|Audio-Noise-Generation/generateWaveWhiteNoise.ck||Generate Wave White Noise|AudioWaveGenerator",
    "AUD-15|Audio-Sweep-Generation/sweepWaveFrequency.ck||Sweep Wave Frequency|AudioWaveGenerator|Audio-Sweep-Generation/generateLinearWaveSweep.ck||Generate Linear Wave Sweep|AudioWaveGenerator|Audio-Sweep-Generation/generateLogWaveSweep.ck||Generate Log Wave Sweep|AudioWaveGenerator",
    "AUD-16|Silence-Click-Tracks-and-DTMF/generateWaveSilence.ck||Generate Wave Silence|AudioWaveGenerator|Silence-Click-Tracks-and-DTMF/renderWaveRhythmPattern.ck||Render Wave Rhythm Pattern|AudioWaveGenerator|Silence-Click-Tracks-and-DTMF/renderWaveClickTrack.ck||Render Wave Click Track|AudioWaveGenerator",
    "AUD-17|Programmable-Audio-Synthesis/synthesizeWaveDrum.ck||Synthesize Wave Drum|AudioWaveGenerator|Programmable-Audio-Synthesis/synthesizeWavePluckedString.ck||Synthesize Wave Plucked String|AudioWaveGenerator|Programmable-Audio-Synthesis/implementCustomWaveGenerator.ck||Implement Custom Wave Generator|AudioWaveGenerator",
    "AUD-18|Wave-Gain-and-Polarity/invertWavePolarity.ck||Invert Wave Polarity|AudioWaveLevels|Wave-Gain-and-Polarity/applyLinearWaveGain.ck||Apply Linear Wave Gain|AudioWaveLevels|Wave-Gain-and-Polarity/applyWaveGainInDecibels.ck||Apply Wave Gain In Decibels|AudioWaveLevels",
    "AUD-19|Wave-Peak-Normalization-and-DC-Offset/normalizeWavePeak.ck||Normalize Wave Peak|AudioWaveLevels|Wave-Peak-Normalization-and-DC-Offset/removeWaveDcOffset.ck||Remove Wave Dc Offset|AudioWaveLevels|Wave-Peak-Normalization-and-DC-Offset/normalizeWaveChannelsIndependently.ck||Normalize Wave Channels Independently|AudioWaveLevels",
    "AUD-20|Wave-Loudness-Measurement-and-Normalization/measureWaveRms.ck||Measure Wave Rms|AudioWaveLevels / AudioWaveGenerator|Wave-Loudness-Measurement-and-Normalization/measureWaveIntegratedLoudness.ck||Measure Wave Integrated Loudness|AudioWaveLevels / AudioWaveGenerator|Wave-Loudness-Measurement-and-Normalization/normalizeWavePerceivedLoudness.ck||Normalize Wave Perceived Loudness|AudioWaveLevels / AudioWaveGenerator",
    "AUD-21|Wave-Dynamic-Range-Compression/setWaveCompressorRatio.ck||Set Wave Compressor Ratio|AudioWaveDynamics|Wave-Dynamic-Range-Compression/softenWaveCompressorKnee.ck||Soften Wave Compressor Knee|AudioWaveDynamics|Wave-Dynamic-Range-Compression/setWaveCompressorRelease.ck||Set Wave Compressor Release|AudioWaveDynamics",
    "AUD-22|Wave-Peak-Limiting/limitWavePeaks.ck||Limit Wave Peaks|AudioWaveDynamics|Wave-Peak-Limiting/setWaveLimiterCeiling.ck||Set Wave Limiter Ceiling|AudioWaveDynamics|Wave-Peak-Limiting/setWaveLimiterRelease.ck||Set Wave Limiter Release|AudioWaveDynamics",
    "AUD-23|Wave-Gating-and-Sidechain-Ducking/gateWaveNoise.ck||Gate Wave Noise|AudioWaveDynamics|Wave-Gating-and-Sidechain-Ducking/duckWaveUnderSidechain.ck||Duck Wave Under Sidechain|AudioWaveDynamics|Wave-Gating-and-Sidechain-Ducking/chooseWaveDuckingControl.ck||Choose Wave Ducking Control|AudioWaveDynamics",
    "AUD-24|Wave-Frequency-Filters/lowPassWave.ck||Low Pass Wave|AudioWaveEqualizer / AudioWaveGenerator|Wave-Frequency-Filters/highPassWave.ck||High Pass Wave|AudioWaveEqualizer / AudioWaveGenerator|Wave-Frequency-Filters/bandPassWave.ck||Band Pass Wave|AudioWaveEqualizer / AudioWaveGenerator",
    "AUD-25|Wave-Filter-Design/filterWaveButterworth.ck||Filter Wave Butterworth|AudioWaveEqualizer / AudioWaveGenerator|Wave-Filter-Design/chooseWaveFilterOrder.ck||Choose Wave Filter Order|AudioWaveEqualizer / AudioWaveGenerator|Wave-Filter-Design/filterWaveChebyshevOne.ck||Filter Wave Chebyshev One|AudioWaveEqualizer / AudioWaveGenerator",
    "AUD-26|Wave-Graphic-Equalization/setWaveGraphicEqGain.ck||Set Wave Graphic Eq Gain|AudioWaveEqualizer / AudioWaveGenerator|Wave-Graphic-Equalization/chooseWaveEqBands.ck||Choose Wave Eq Bands|AudioWaveEqualizer / AudioWaveGenerator|Wave-Graphic-Equalization/interpolateWaveGraphicEqCurve.ck||Interpolate Wave Graphic Eq Curve|AudioWaveEqualizer / AudioWaveGenerator",
    "AUD-27|Wave-Parametric-Equalization/applyWaveShelvingEq.ck||Apply Wave Shelving Eq|AudioWaveEqualizer / AudioWaveGenerator|Wave-Parametric-Equalization/narrowWaveParametricQ.ck||Narrow Wave Parametric Q|AudioWaveEqualizer / AudioWaveGenerator|Wave-Parametric-Equalization/cutWaveParametricGain.ck||Cut Wave Parametric Gain|AudioWaveEqualizer / AudioWaveGenerator",
    "AUD-28|Wave-Frequency-Response/applyArbitraryWaveResponse.ck||Apply Arbitrary Wave Response|AudioWaveEqualizer / AudioWaveGenerator",
    "AUD-29|Wave-Noise-Profile-Reduction/learnWaveNoiseProfile.ck||Learn Wave Noise Profile|AudioWaveGenerator|Wave-Noise-Profile-Reduction/reduceWaveProfiledNoise.ck||Reduce Wave Profiled Noise|AudioWaveGenerator|Wave-Noise-Profile-Reduction/smoothWaveNoiseReduction.ck||Smooth Wave Noise Reduction|AudioWaveGenerator",
    "AUD-30|Wave-Click-and-Crackle-Repair/removeWaveCrackle.ck||Remove Wave Crackle|AudioWaveRepair|Wave-Click-and-Crackle-Repair/repairWaveDiscontinuity.ck||Repair Wave Discontinuity|AudioWaveRepair|Wave-Click-and-Crackle-Repair/removeWaveClick.ck||Remove Wave Click|AudioWaveRepair",
    "AUD-31|Missing-Wave-Sample-Reconstruction/reconstructMissingWaveSamples.ck||Reconstruct Missing Wave Samples|AudioWaveRepair",
    "AUD-33|Wave-Hum-and-Harmonic-Removal/notchWaveFrequency.ck||Notch Wave Frequency|AudioWaveRestoration / AudioWaveGenerator|Wave-Hum-and-Harmonic-Removal/removeWaveMainsHum.ck||Remove Wave Mains Hum|AudioWaveRestoration / AudioWaveGenerator|Wave-Hum-and-Harmonic-Removal/suppressUnwantedWaveHarmonics.ck||Suppress Unwanted Wave Harmonics|AudioWaveRestoration / AudioWaveGenerator",
    "AUD-34|Wave-De-Essing/attenuateWaveSibilance.ck||Attenuate Wave Sibilance|AudioWaveRestoration / AudioWaveGenerator",
    "AUD-35|Wave-Pitch-Shifting/transposeWaveAtFixedDuration.ck||Transpose Wave At Fixed Duration|AudioWaveGenerator",
    "AUD-36|Wave-Time-Stretching/stretchWaveAtFixedPitch.ck||Stretch Wave At Fixed Pitch|AudioWaveGenerator",
    "AUD-37|Wave-Speed-and-Pitch-Changes/changeWaveSpeedAndPitch.ck||Change Wave Speed And Pitch|AudioWaveGenerator",
    "AUD-38|Wave-Tempo-and-Pitch-Ramps/rampWaveTempo.ck||Ramp Wave Tempo|AudioWaveGenerator|Wave-Tempo-and-Pitch-Ramps/rampWavePitch.ck||Ramp Wave Pitch|AudioWaveGenerator",
    "AUD-39|Wave-Resampling-and-Reversal/resampleWaveBuffer.ck||Resample Wave Buffer|AudioWaveTime|Wave-Resampling-and-Reversal/repeatWaveBuffer.ck||Repeat Wave Buffer|AudioWaveTime|Wave-Resampling-and-Reversal/convertWaveSampleRate.ck||Convert Wave Sample Rate|AudioWaveTime",
    "AUD-40|Wave-Fades/shapeWaveFadeCurve.ck||Shape Wave Fade Curve|AudioWaveTime|Wave-Fades/fadeWaveIn.ck||Fade Wave In|AudioWaveTime|Wave-Fades/fadeWaveOut.ck||Fade Wave Out|AudioWaveTime",
    "AUD-41|Wave-Overlap-and-Crossfading/overlapWaveClips.ck||Overlap Wave Clips|AudioWaveCrossfade|Wave-Overlap-and-Crossfading/overlapWaveTracks.ck||Overlap Wave Tracks|AudioWaveCrossfade|Wave-Overlap-and-Crossfading/useComplementaryWaveCrossfadeGains.ck||Use Complementary Wave Crossfade Gains|AudioWaveCrossfade",
    "AUD-42|Wave-Delay-and-Echo/echoWaveImpulse.ck||Echo Wave Impulse|AudioWaveEffects|Wave-Delay-and-Echo/feedBackWaveDelay.ck||Feed Back Wave Delay|AudioWaveEffects|Wave-Delay-and-Echo/applyMultipleWaveDelayTaps.ck||Apply Multiple Wave Delay Taps|AudioWaveEffects",
    "AUD-43|Wave-Reverberation/renderWaveReverb.ck||Render wave reverb|AudioWaveEffects|Wave-Reverberation/mixDryAndWetWaveReverb.ck||Mix dry and wet wave reverb|AudioWaveEffects|Wave-Reverberation/setWaveReverbPreDelay.ck||Set wave reverb pre delay|AudioWaveEffects",
    "AUD-44|Wave-Distortion-and-Saturation/clipWavePeaks.ck||Clip wave peaks|AudioWaveEffects|Wave-Distortion-and-Saturation/saturateWaveSoftly.ck||Saturate wave softly|AudioWaveEffects|Wave-Distortion-and-Saturation/shapeWaveWithCubicCurve.ck||Shape wave with cubic curve|AudioWaveEffects",
    "AUD-45|Wave-Modulation-and-Vocoding/applyWaveTremolo.ck||Apply wave tremolo|AudioWaveEffects|Wave-Modulation-and-Vocoding/applyWaveWah.ck||Apply wave wah|AudioWaveEffects / AudioWaveGenerator|Wave-Modulation-and-Vocoding/applyWavePhaser.ck||Apply wave phaser|AudioWaveEffects / AudioWaveGenerator",
    "AUD-46|Wave-Signal-Statistics/measureWaveMean.ck||Measure wave mean|AudioWaveAnalysis|Wave-Signal-Statistics/measureWaveMaximum.ck||Measure wave maximum|AudioWaveAnalysis|Wave-Signal-Statistics/measureWaveMinimum.ck||Measure wave minimum|AudioWaveAnalysis",
    "AUD-47|Wave-Spectrum-and-Correlation-Analysis/computeWaveRealCepstrum.ck||Compute wave real cepstrum|AudioWaveGenerator|Wave-Spectrum-and-Correlation-Analysis/measureWaveSpectrumPower.ck||Measure wave spectrum power|AudioWaveGenerator|Wave-Spectrum-and-Correlation-Analysis/measureWaveSpectrumAmplitude.ck||Measure wave spectrum amplitude|AudioWaveGenerator",
    "AUD-48|Wave-Beat-and-Attack-Detection/listWaveRhythmEvents.ck||List wave rhythm events|AudioWaveAnalysis / AudioWaveGenerator|Wave-Beat-and-Attack-Detection/detectWaveAttacks.ck||Detect wave attacks|AudioWaveAnalysis / AudioWaveGenerator|Wave-Beat-and-Attack-Detection/estimateWaveBeatGrid.ck||Estimate wave beat grid|AudioWaveAnalysis / AudioWaveGenerator",
    "AUD-49|Wave-Activity-and-Silence-Detection/segmentWaveByActivity.ck||Segment wave by activity|AudioWaveAnalysis / AudioWaveGenerator|Wave-Activity-and-Silence-Detection/findWaveActiveRegions.ck||Find wave active regions|AudioWaveAnalysis / AudioWaveGenerator|Wave-Activity-and-Silence-Detection/findWaveSilentRegions.ck||Find wave silent regions|AudioWaveAnalysis / AudioWaveGenerator",
    "AUD-50|Wave-Voice-to-Noise-Analysis/measureWaveVoiceToNoiseContrast.ck||Measure wave voice to noise contrast|AudioWaveAnalysis",
    "AUD-51|Wave-Analysis-Data-Export/exportWaveSamplesTsv.ck|%samples.tsv|Export wave samples tsv|AudioWaveExport",
    "AUD-52|Wave-Spectral-Visualization/mapWaveSpectrumOnLinearAxis.ck||Map wave spectrum on linear axis|AudioWaveSpectral / AudioWaveGenerator|Wave-Spectral-Visualization/mapWaveTimeAndFrequency.ck||Map wave time and frequency|AudioWaveSpectral / AudioWaveGenerator|Wave-Spectral-Visualization/mapWaveSpectrumOnLogAxis.ck||Map wave spectrum on log axis|AudioWaveSpectral / AudioWaveGenerator",
    "AUD-53|Wave-Time-Frequency-Selection/editWaveTimeFrequencyRectangle.ck||Edit wave time frequency rectangle|AudioWaveSpectral / AudioWaveGenerator",
    "AUD-54|Wave-Spectral-Region-Editing/deleteWaveSpectralRegion.ck||Delete wave spectral region|AudioWaveSpectral / AudioWaveGenerator|Wave-Spectral-Region-Editing/amplifyWaveSpectralRegion.ck||Amplify wave spectral region|AudioWaveSpectral / AudioWaveGenerator|Wave-Spectral-Region-Editing/attenuateWaveSpectralRegion.ck||Attenuate wave spectral region|AudioWaveSpectral / AudioWaveGenerator",
    "AUD-55|Wave-Spectral-Resynthesis/resynthesizeAudio.ck||Resynthesize audio|AudioWaveSpectral / AudioWaveGenerator|Wave-Spectral-Resynthesis/changeSpectralOverlap.ck||Change spectral overlap|AudioWaveSpectral / AudioWaveGenerator|Wave-Spectral-Resynthesis/chooseWaveResynthesisWindow.ck||Choose wave resynthesis window|AudioWaveSpectral / AudioWaveGenerator",
    "AUD-56|Audio-Capture-Sources-and-Channels/captureMono.ck||Capture mono|AudioWaveRecording|Audio-Capture-Sources-and-Channels/captureStereo.ck||Capture stereo|AudioWaveRecording|Audio-Capture-Sources-and-Channels/selectCaptureSource.ck||Select capture source|AudioWaveRecording",
    "AUD-57|Audio-Capture-Timing-and-Triggers/setCaptureDuration.ck||Set capture duration|AudioWaveRecording|Audio-Capture-Timing-and-Triggers/scheduleAudioCapture.ck||Schedule audio capture|AudioWaveRecording|Audio-Capture-Timing-and-Triggers/triggerAudioCapture.ck||Trigger audio capture|AudioWaveRecording",
    "AUD-58|Wave-Audio-Playback/playAudioInterval.ck||Play audio interval|AudioWavePlayback|Wave-Audio-Playback/soloAudioChannel.ck||Solo audio channel|AudioWavePlayback|Wave-Audio-Playback/loopWavePlayback.ck||Loop wave playback|AudioWavePlayback / AudioWaveRecording",
    "AUD-59|Audio-Overdub-and-Latency/measureAudioLatency.ck||Measure audio latency|AudioWaveRecording|Audio-Overdub-and-Latency/overdubAudioBuffer.ck||Overdub audio buffer|AudioWaveRecording|Audio-Overdub-and-Latency/alignAudioOverdub.ck||Align audio overdub|AudioWaveRecording",
    "AUD-60|Uncompressed-Audio-File-Exchange/roundTripWav.ck|%result.wav|Round Trip Wav|AudioIO",
    "AUD-61|Compressed-Audio-File-Exchange/roundTripFlac.ck|%result.flac|Round Trip Flac|AudioIO",
    "AUD-62|Audio-File-Metadata-and-Cue-Markers/tagWavTitle.ck|%result.wav|Tag Wav Title|AudioIO",
    "AUD-63|Wave-PCM-Export-and-Dithering/export24BitPcm.ck|%result.wav|Export24Bit Pcm|AudioIO",
    "AUD-64|Wave-Audio-Effect-Chains/chainAudioEffects.ck||Chain audio effects|AudioWaveChain / AudioWaveEffects|Wave-Audio-Effect-Chains/bypassAudioEffect.ck||Bypass audio effect|AudioWaveChain / AudioWaveEffects|Wave-Audio-Effect-Chains/reuseAudioEffect.ck||Reuse audio effect|AudioWaveChain / AudioWaveEffects",
    "AUD-67|Wave-Audio-Backup-and-Recovery/recoverWaveFromBackup.ck|%result.wav|Recover wave from backup|AudioIO"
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
    source.replace("me.dir()", "\"" + exampleRoot + script.substring(0, script.rfind("/") + 1) + "\"");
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
