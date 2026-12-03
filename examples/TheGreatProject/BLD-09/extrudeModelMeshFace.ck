// BLD-09.01: extrude a quad to create a cap and side walls.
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
check(mesh.extrudeFace(0,0,@(0,0,1)),"extrude along mesh-local Z");
check(mesh.faces(0)==5 && mesh.meshVertices(0)==8 && mesh.vertexAt(0,4,2)==1,"verify the geometry");
<<< "mesh result",mesh.meshVertices(0),mesh.faces(0) >>>;
