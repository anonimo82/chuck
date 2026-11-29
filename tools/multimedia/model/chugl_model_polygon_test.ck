@import "ModelSceneBridge.ck";

fun void check(int condition, string label) {
    if(!condition) {
        <<< "FAIL", label >>>;
        me.exit();
    }
    <<< "PASS", label >>>;
}

Model3D model;
check(model.createPolygonMesh([0.0,0.0,0.0, 2.0,0.0,0.0, 2.0,2.0,0.0,
      1.0,1.0,0.0, 0.0,2.0,0.0],[5],[0,1,2,3,4]), "create concave polygon");
check(model.setUV(0,[0.0,0.0,1.0,0.0,1.0,1.0,0.5,0.5,0.0,1.0]),
      "set source UVs");
ModelSceneBridge bridge;
check(bridge.bind(model) && bridge.instances.size()==1, "bind polygon without stored normals");
check(bridge.geometryViews[0].geometry.indices().size()==9 &&
      bridge.geometryViews[0].geometry.positions().size()==5, "upload triangles and original vertices");
check(bridge.geometryViews[0].geometry.uvs()[3].x==0.5 &&
      bridge.geometryViews[0].geometry.normals()[0].z==1.0, "transfer UVs and computed normals");
check(model.faceSize(0,0)==5 && !model.hasNormals(0), "leave source topology and normals untouched");
check(bridge.refresh() && bridge.geometryViews[0].triangleCount==3,
      "refresh polygon view without changing its topology");
