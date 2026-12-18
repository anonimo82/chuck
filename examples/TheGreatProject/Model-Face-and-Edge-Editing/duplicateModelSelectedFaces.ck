// BLD-09.03: duplicate selected adjacent faces with independent vertices.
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
check(mesh.duplicateFaces(0,[0,1]),"copy both selected faces");
check(mesh.faces(0)==4 && mesh.meshVertices(0)==8 && mesh.faceIndex(0,2,0)>=4,"verify the geometry");
<<< "mesh result",mesh.meshVertices(0),mesh.faces(0) >>>;
