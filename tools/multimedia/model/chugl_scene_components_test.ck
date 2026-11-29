@import "ModelSceneBridge.ck";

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
