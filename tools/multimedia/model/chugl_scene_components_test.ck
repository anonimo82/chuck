@import "ModelSceneBridge.ck";
@import "ModelTransformConstraints.ck";
@import "ModelSceneLibrary.ck";

fun void check(int condition, string label) {
    if(!condition) {
        <<< "FAIL", label >>>;
        me.exit();
    }
    <<< "PASS", label >>>;
}

Model3D model;
check(model.load("scene.gltf"), "load scene fixture");
ModelSceneBridge bridge;
check(bridge.bind(model) && bridge.bindViewComponents(), "bind view components");
check(bridge.cameras.size()==1 && bridge.lights.size()==1, "component counts");
bridge.cameras[0] @=> GCamera camera;
bridge.lights[0] $ GSpotLight @=> GSpotLight spot;
check(camera.parent()==bridge.nodes[2] && spot.parent()==bridge.nodes[3],
      "camera and light hierarchy");
check(Math.fabs(camera.fov()-0.8)<0.00001 && Math.fabs(camera.aspect()-1.5)<0.00001,
      "perspective vertical field of view");
check(Math.fabs(camera.clipNear()-0.1)<0.00001 && camera.clipFar()==30.0,
      "camera clipping");
check(Math.fabs(spot.angleMin()-0.15)<0.00001 && Math.fabs(spot.angleMax()-0.5)<0.00001,
      "spot cone");
check(spot.color().x==1.0 && spot.color().y==0.5 && spot.color().z==2.0,
      "light color and intensity");
check(camera.forward().z < -0.9999 && spot.forward().z < -0.9999,
      "component orientation");
check(model.sampleAnimation(0,1.0,0) && bridge.refresh(), "refresh ancestor pose");
check(Math.fabs(camera.posWorld().x-1.0)<0.00001 && camera.posWorld().z==3.0,
      "camera follows animated parent");
check(Math.fabs(spot.posWorld().x-1.0)<0.00001, "light follows animated parent");
check(bridge.bindViewComponents() && bridge.cameras[0]!=camera &&
      camera.parent()==null && spot.parent()==null, "replace previous components");
bridge.cameras[0] @=> camera;
bridge.clear();
check(camera.parent()==null && bridge.cameras.size()==0 && bridge.lights.size()==0,
      "clear view components");
check(bridge.bind(model) && bridge.instances.size()==2, "bind independent meshes");
check(bridge.instances[0].geometry()!=bridge.instances[1].geometry() &&
      bridge.instances[0].material()!=bridge.instances[1].material(),
      "default attachments own independent resources");
check(bridge.bind(model,1) && bridge.instances.size()==2 &&
      bridge.geometryViews.size()==1 && bridge.appearances.size()==1,
      "opt-in reuses one resource pair");
check(bridge.instances[0]!=bridge.instances[1] &&
      bridge.instances[0].geometry()==bridge.instances[1].geometry() &&
      bridge.instances[0].material()==bridge.instances[1].material(),
      "distinct objects share geometry and material");
check(bridge.instances[0].parent()==bridge.nodes[1] &&
      bridge.instances[1].parent()==bridge.nodes[4],
      "preserve independent parent transforms");
check(!bridge.bind(model,2) && bridge.instances.size()==2,
      "invalid sharing option preserves binding");
check(model.sampleAnimation(0,2.0,0) && bridge.refresh() &&
      Math.fabs(bridge.instances[0].posWorld().x-2.0)<0.00001 &&
      bridge.instances[1].posWorld().y==2.0 && bridge.instances[1].posWorld().x==0.0,
      "refresh keeps instance transforms independent");
bridge.instances[0] @=> GMesh removed;
bridge.instances[1] @=> GMesh survivor;
check(!bridge.removeInstance(-1) && !bridge.removeInstance(2) &&
      bridge.instances.size()==2, "invalid removals preserve instances");
check(bridge.removeInstance(0) && removed.parent()==null, "detach selected instance");
check(bridge.instances.size()==1 && bridge.instances[0]==survivor &&
      survivor.parent()==bridge.nodes[4], "preserve surviving attachment");
check(bridge.geometryViews.size()==1 && bridge.appearances.size()==1 &&
      survivor.geometry()==removed.geometry(), "retain resources while shared");
check(bridge.refresh() && model.nodeMeshes(1)==1 && model.nodeMeshes(4)==1,
      "refresh works and source attachments remain");
check(bridge.removeInstance(0) && survivor.parent()==null &&
      bridge.instances.size()==0 && bridge.geometryViews.size()==0 &&
      bridge.appearances.size()==0 && bridge.refresh(), "drop final resource pair");
check(!bridge.removeInstance(0) && bridge.bind(model) && bridge.instances.size()==2,
      "rebind reconstructs source attachments");
bridge.instances[1] @=> survivor;
check(bridge.removeInstance(0) && bridge.geometryViews.size()==1 &&
      bridge.geometryViews[0].geometry==survivor.geometry() && bridge.refresh(),
      "compact independent resources");
check(bridge.removeInstance(0) && bridge.geometryViews.size()==0 &&
      survivor.parent()==null, "remove instance after resource compaction");

Model3D converted;
Geometry inputGeometry;
inputGeometry.positions([@(0.0,0.0,0.0), @(2.0,0.0,0.0), @(0.0,1.0,0.0)]);
inputGeometry.uvs([@(0.0,0.0), @(1.0,0.0), @(0.0,1.0)]);
inputGeometry.indices([0,1,2]);
check(ModelGeometryBridge.copyTrianglesToModel(inputGeometry,converted),
      "convert indexed triangle data");
check(converted.meshes()==1 && converted.meshVertices(0)==3 &&
      converted.faces(0)==1 && converted.faceIndex(0,0,2)==2,
      "preserve topology");
float convertedUV[6], convertedNormals[9];
check(converted.exportUV(0,convertedUV) && convertedUV[2]==1.0,
      "preserve UV coordinates");
check(converted.exportNormals(0,convertedNormals) && convertedNormals[2]==1.0,
      "compute destination normals");
check(converted.setVertex(1,4.0,0.0,0.0) && inputGeometry.positions()[1].x==2.0,
      "converted mesh owns its editable positions");
inputGeometry.indices([0,1,3]);
check(!ModelGeometryBridge.copyTrianglesToModel(inputGeometry,converted) &&
      converted.vertexAt(0,1,0)==4.0, "invalid indices preserve destination");
inputGeometry.indices([0,1,2]);
inputGeometry.uvs([@(0.0,0.0)]);
check(!ModelGeometryBridge.copyTrianglesToModel(inputGeometry,converted) &&
      converted.vertexAt(0,1,0)==4.0, "invalid UV count preserves destination");
Geometry unindexed;
unindexed.positions([@(0.0,0.0,0.0), @(3.0,0.0,0.0), @(0.0,1.0,0.0)]);
check(ModelGeometryBridge.copyTrianglesToModel(unindexed,converted) &&
      converted.faceIndex(0,0,2)==2 && unindexed.indices().size()==0,
      "convert unindexed triangles without editing source");
check(!ModelGeometryBridge.copyTrianglesToModel(null,converted) &&
      !ModelGeometryBridge.copyTrianglesToModel(unindexed,null) &&
      converted.vertexAt(0,1,0)==3.0, "reject null arguments");

GGen oldParent, target, singular, shearParent;
oldParent.pos(@(2.0,-1.0,3.0));
oldParent.rotZ(0.6);
oldParent.sca(@(2.0,2.0,2.0));
target.pos(@(-2.0,3.0,1.0));
target.rotY(-0.4);
target.sca(@(0.5,0.5,0.5));
GGen moved --> oldParent;
moved.pos(@(1.0,2.0,-1.0));
moved.rotX(0.3);
moved.sca(@(-1.0,0.75,1.5));
GGen dependent --> moved;
dependent.pos(@(0.5,1.0,0.25));
@(1.0,0.5,0.25) => vec3 queryPoint;
moved.posWorld() => vec3 originalOrigin;
moved.posLocalToWorld(queryPoint) => vec3 originalPoint;
dependent.posWorld() => vec3 dependentOrigin;
check(ModelSceneBridge.reparentPreservingWorld(moved,target) &&
      moved.parent()==target, "reparent to new scene node");
check((moved.posWorld()-originalOrigin).magnitude()<0.0001 &&
      (moved.posLocalToWorld(queryPoint)-originalPoint).magnitude()<0.0001,
      "preserve world origin and reflected basis");
check((dependent.posWorld()-dependentOrigin).magnitude()<0.0001 &&
      dependent.parent()==moved, "preserve descendant placement");
check(!ModelSceneBridge.reparentPreservingWorld(moved,dependent) &&
      moved.parent()==target, "reject parenting cycle");
check(ModelSceneBridge.reparentPreservingWorld(moved,target) &&
      target.numChildren()==1, "same parent succeeds without duplication");
singular.sca(@(0.0,1.0,1.0));
check(!ModelSceneBridge.reparentPreservingWorld(moved,singular) &&
      moved.parent()==target, "reject singular parent");
shearParent.sca(@(2.0,1.0,1.0));
shearParent.rotZ(0.4);
check(!ModelSceneBridge.reparentPreservingWorld(moved,shearParent) &&
      (moved.posLocalToWorld(queryPoint)-originalPoint).magnitude()<0.0001 &&
      moved.parent()==target, "reject shear without edits");
check(ModelSceneBridge.reparentPreservingWorld(moved,null) && moved.parent()==null &&
      (moved.posLocalToWorld(queryPoint)-originalPoint).magnitude()<0.0001,
      "detach while preserving world placement");
check(!ModelSceneBridge.reparentPreservingWorld(null,target),
      "reject null object");

Model3D animatedMesh;
check(animatedMesh.createMesh([0.0,0.0,0.0, 1.0,0.0,0.0, 0.0,1.0,0.0],[0,1,2]) &&
      animatedMesh.computeNormals(0) && animatedMesh.setSkin(0,1,[1.0,1.0,1.0]),
      "create skinned anchor fixture");
check(bridge.bind(animatedMesh), "bind skinned anchor fixture");
check(bridge.boneAnchor(0,1)==null && bridge.vertexAnchor(1,0)==null &&
      bridge.vertexAnchor(0,3)==null, "reject invalid anchor targets");
bridge.boneAnchor(0,0) @=> GGen jointAnchor;
bridge.vertexAnchor(0,1) @=> GGen surfaceAnchor;
check(jointAnchor!=null && jointAnchor.parent()==bridge.nodes[animatedMesh.boneNodeIndex(0,0)],
      "bone anchor attaches to the matching node");
check(surfaceAnchor!=null && surfaceAnchor.parent()==bridge.instances[0] &&
      surfaceAnchor.pos().x==1.0, "vertex anchor starts at the rest position");
GGen payload --> jointAnchor;
payload.posX(0.5);
check(animatedMesh.setBonePose(0,0,2.0,0.0,0.0,0.0,0.0,0.0) &&
      bridge.refresh(), "refresh sampled anchor pose");
check(jointAnchor.posWorld().x==2.0 && payload.posWorld().x==2.5,
      "bone attachment inherits the joint pose");
check(surfaceAnchor.posWorld().x==3.0 && animatedMesh.vertexAt(0,1,0)==1.0,
      "vertex anchor follows deformation without editing rest data");
check(bridge.removeInstance(0) && surfaceAnchor.parent()==null &&
      jointAnchor.parent()!=null, "removal detaches only instance anchors");
bridge.clear();
check(jointAnchor.parent()==null && payload.parent()==jointAnchor,
      "clear disconnects the bone anchor and preserves caller hierarchy");
check(bridge.bind(model,1), "bind shared static resources for anchoring");
bridge.vertexAnchor(0,1) @=> GGen firstAnchor;
bridge.vertexAnchor(1,1) @=> GGen remainingAnchor;
check(firstAnchor!=null && remainingAnchor!=null && firstAnchor.parent()!=remainingAnchor.parent(),
      "shared geometry has per-instance anchors");
check(bridge.removeInstance(0) && firstAnchor.parent()==null &&
      remainingAnchor.parent()==bridge.instances[0] && bridge.refresh(),
      "surviving anchor follows the compacted instance list");
check(remainingAnchor.posWorld().x==1.0 && remainingAnchor.posWorld().y==2.0,
      "surviving anchor retains its instance transform");
bridge.clear();
check(remainingAnchor.parent()==null, "clear detaches remaining vertex anchor");

GGen constraintParent, driven, constraintTarget;
constraintParent.pos(@(4.0,0.0,0.0)).sca(@(2.0,2.0,2.0));
driven --> constraintParent;
constraintTarget.pos(@(1.0,2.0,3.0));
constraintTarget.rot(@(0.1,0.2,0.3));
constraintTarget.sca(@(2.0,3.0,4.0));
check(ModelTransformConstraints.copyLocal(driven,constraintTarget,6) &&
      driven.pos().magnitude()==0.0 && driven.sca().y==3.0 &&
      (driven.rot()-constraintTarget.rot()).magnitude()<0.00001,"local rotation and scale");
check(ModelTransformConstraints.copyLocal(driven,constraintTarget,1) &&
      (driven.pos()-constraintTarget.pos()).magnitude()<0.00001,"local position");
check(ModelTransformConstraints.follow(driven,constraintTarget,@(0.0,0.0,4.0)) &&
      (driven.posWorld()-@(1.0,2.0,7.0)).magnitude()<0.00001,"world follow");
check(ModelTransformConstraints.limitDistance(driven,constraintTarget,1.0,2.0) &&
      (driven.posWorld()-@(1.0,2.0,5.0)).magnitude()<0.00001 &&
      !ModelTransformConstraints.limitDistance(driven,constraintTarget,2.0,1.0),"distance clamp");
check(ModelTransformConstraints.orient(driven,constraintTarget,@(0.0,1.0,0.0)) &&
      driven.forward().z< -0.99999 &&
      !ModelTransformConstraints.orient(driven,constraintTarget,@(0.0,0.0,1.0)),"target orientation");
ModelCurveDriver driver;
KeyframeCurve curve;
check(curve.add(0.0,2.0,"linear") && curve.add(1.0,6.0,"linear") &&
      ModelTransformConstraints.curvePosition(driven,0,driver,curve,0.5,0) &&
      Math.fabs(driven.pos().x-4.0)<0.00001,"curve-driven local position");

ModelSceneLibrary library;
library.create(model,0.5) @=> GScene libraryScene;
check(libraryScene!=null && libraryScene.camera()!=null &&
      Math.fabs(libraryScene.camera().clipNear()-0.05)<0.00001 &&
      Math.fabs(libraryScene.camera().clipFar()-15.0)<0.00001 &&
      library.create(model,0.0)==null,"create scaled scene");
libraryScene.backgroundColor(@(0.2,0.3,0.4));
libraryScene.ambient(@(0.1,0.1,0.1));
library.duplicate(libraryScene) @=> GScene sceneCopy;
check(sceneCopy!=null && sceneCopy!=libraryScene && sceneCopy.camera()!=libraryScene.camera() &&
      (sceneCopy.backgroundColor()-libraryScene.backgroundColor()).magnitude()<0.00001 &&
      (sceneCopy.ambient()-libraryScene.ambient()).magnitude()<0.00001,"duplicate scene and environment");
check(library.remove(libraryScene) && !library.remove(libraryScene) &&
      library.indexOf(sceneCopy)==0,"drop scene independently");
