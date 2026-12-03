// BLD-11.01: remove a coplanar diagonal while preserving the boundary.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
[0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0] @=> float vertices[];
check(mesh.createMesh(vertices,[0,1,2,0,2,3]),"create a square from two triangles");
check(mesh.dissolveEdge(0,0,2),"dissolve the shared diagonal");
check(mesh.faces(0)==1 && mesh.faceSize(0,0)==4 && mesh.meshVertices(0)==4,"verify the geometry");
<<< "mesh result",mesh.meshVertices(0),mesh.faces(0) >>>;
