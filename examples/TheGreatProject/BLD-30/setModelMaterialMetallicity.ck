// BLD-30.02: assign a normalized metallic factor.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]),"create a planar triangle");

check(mesh.setPbrMaterial(0,@(0.25,0.5,0.75),0.750,0.500,@(0,0,0)),"set the generated material properties");
float properties[6];
check(mesh.exportMaterial(0,properties),"read the material values");
check(properties[4]==0.75,"verify the result");
<<< "result",properties[4] >>>;
