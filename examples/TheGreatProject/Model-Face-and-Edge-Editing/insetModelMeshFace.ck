// BLD-09.02: inset a convex face and retain a surrounding border.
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
check(mesh.insetFace(0,0,0.25),"inset by a quarter unit");
check(mesh.faces(0)==5 && mesh.meshVertices(0)==8 && mesh.vertexAt(0,4,0)==0.25,"verify the geometry");
<<< "mesh result",mesh.meshVertices(0),mesh.faces(0) >>>;
