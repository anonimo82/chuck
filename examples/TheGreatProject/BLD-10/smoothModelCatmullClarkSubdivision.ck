// BLD-10.02: subdivide and smooth the boundary of a quad.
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
check(mesh.subdivideCatmullClark(0),"apply the topology edit");
check(mesh.faces(0)==4 && mesh.faceSize(0,0)==4 && mesh.vertexAt(0,0,0)==0.25,"verify the geometry");
<<< "mesh result",mesh.meshVertices(0),mesh.faces(0) >>>;
