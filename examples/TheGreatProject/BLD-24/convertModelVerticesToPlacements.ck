// BLD-24.05: convert mesh vertices into a placement array.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],[0,1,2]),"create a planar triangle");

vec3 positions[3];
Model3D result;
check(mesh.vertexPlacements(0,positions) && result.placeMeshFrom(mesh,0,positions),"reuse source vertices as instance positions");
check(positions[2]==@(0,2,0) && result.faces(0)==3,"verify the result");
<<< "result",positions[2],result.faces(0) >>>;
