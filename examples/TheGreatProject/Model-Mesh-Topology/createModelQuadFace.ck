// BLD-08.05: create a mesh with an editable quadrilateral.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
[0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0] @=> float vertices[];
check(mesh.createPolygonMesh(vertices,[4],[0,1,2,3]),"create a square quad");
check(mesh.faces(0)==1 && mesh.faceSize(0,0)==4,"verify the geometry");
<<< "mesh result",mesh.faces(0),mesh.faceSize(0,0) >>>;
