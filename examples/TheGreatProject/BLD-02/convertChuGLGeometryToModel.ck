// BLD-02.05: convert indexed ChuGL triangles into editable model geometry.
@import "../../../tools/multimedia/model/ModelGeometryBridge.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


Geometry geometry;
geometry.positions([@(0.0,0.0,0.0),@(2.0,0.0,0.0),@(0.0,1.0,0.0)]);
geometry.indices([0,1,2]);
Model3D model;
check(ModelGeometryBridge.copyTrianglesToModel(geometry,model),"convert the indexed geometry");
check(model.meshVertices(0)==3 && model.faces(0)==1,"verify the scene state");
<<< "result",model.meshVertices(0),model.faces(0) >>>;
