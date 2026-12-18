// BLD-12.01: split the triangles of a mesh along a plane.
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
check(mesh.bisectPlane(0,@(1,0,0),@(1,0,0))==2,"bisect both intersected triangles");
check(mesh.faces(0)==4 && mesh.meshVertices(0)==7,"verify the geometry");
<<< "mesh result",mesh.meshVertices(0),mesh.faces(0) >>>;
