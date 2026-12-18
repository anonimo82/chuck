// BLD-24.03: materialize one mesh at each explicit point.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],[0,1,2]),"create a planar triangle");

Model3D placed;
check(placed.placeMeshFrom(mesh,0,[@(1,0,0),@(6,0,0)]),"place triangle copies at two positions");
check(placed.meshVertices(0)==6 && placed.vertexAt(0,0,0)==1 && placed.vertexAt(0,3,0)==6,"verify the result");
<<< "result",placed.meshVertices(0),placed.vertexAt(0,3,0) >>>;
