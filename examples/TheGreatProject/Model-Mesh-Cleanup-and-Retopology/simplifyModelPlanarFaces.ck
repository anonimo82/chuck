// BLD-11.04: simplify eligible adjacent coplanar faces in one pass.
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
check(mesh.simplifyPlanar(0)==1,"merge the two planar triangles");
check(mesh.faces(0)==1 && mesh.faceSize(0,0)==4,"verify the geometry");
<<< "mesh result",mesh.faces(0),mesh.faceSize(0,0) >>>;
