// BLD-09.04: split a quad by connecting opposite vertices.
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
check(mesh.connectFaceVertices(0,0,0,2),"insert the diagonal between vertices zero and two");
check(mesh.faces(0)==2 && mesh.faceSize(0,0)==3 && mesh.faceSize(0,1)==3,"verify the geometry");
<<< "mesh result",mesh.faces(0),mesh.edges(0) >>>;
