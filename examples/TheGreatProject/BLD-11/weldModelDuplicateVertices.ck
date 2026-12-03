// BLD-11.03: merge vertices with identical positions and attributes.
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
check(mesh.weldDuplicateVertices(0)==1,"weld the exact duplicate corner");
check(mesh.meshVertices(0)==4 && mesh.edges(0)==5,"verify the geometry");
<<< "mesh result",mesh.meshVertices(0),mesh.edges(0) >>>;
