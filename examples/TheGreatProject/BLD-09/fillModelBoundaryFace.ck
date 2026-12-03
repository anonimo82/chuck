// BLD-09.06: fill a perimeter using existing mesh vertices.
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
check(mesh.fillFace(0,[3,2,1,0]),"add a face with reversed perimeter winding");
check(mesh.faces(0)==3 && mesh.faceSize(0,2)==4,"verify the geometry");
<<< "mesh result",mesh.faces(0),mesh.faceSize(0,2) >>>;
