// BLD-08.04: export editable triangle index triples.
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
int triangles[6];
check(mesh.exportTriangles(0,triangles),"export both triangles");
check(triangles[2]==2 && triangles[5]==3,"verify the geometry");
<<< "mesh result",triangles[0],triangles[1],triangles[2],triangles[3],triangles[4],triangles[5] >>>;
