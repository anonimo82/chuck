// BLD-13.01: replace a hard interior edge with a bevel strip.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
[0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0,
 0.0,0.0,2.0,2.0,0.0,2.0,2.0,2.0,2.0,0.0,2.0,2.0] @=> float vertices[];
[4,4,4,4,4,4] @=> int sizes[];
[3,2,1,0,4,5,6,7,0,1,5,4,1,2,6,5,2,3,7,6,3,0,4,7] @=> int corners[];
check(mesh.createPolygonMesh(vertices,sizes,corners),"create a six-quad cube");
check(mesh.bevelEdge(0,0,1,0.5,2,1.0),"bevel the shared edge with the requested profile");
check(mesh.faces(0)==8 && mesh.meshVertices(0)==12,"verify the geometry");
<<< "mesh result",mesh.faces(0),mesh.meshVertices(0) >>>;
