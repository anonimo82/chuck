// BLD-11.02: merge selected vertices into an explicit target index.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0,0.0,0.0,0.0],
      [0,1,2,4,2,3]),"create neighboring triangles with coincident but separate corners");
check(mesh.mergeVertices(0,0,[4])==1,"merge the last corner into vertex zero");
check(mesh.meshVertices(0)==4 && mesh.faceIndex(0,1,0)==0,"verify the geometry");
<<< "mesh result",mesh.meshVertices(0),mesh.faces(0) >>>;
