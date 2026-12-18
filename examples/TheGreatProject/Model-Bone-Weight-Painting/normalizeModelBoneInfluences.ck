// BLD-29.02: normalize dense skin weights independently at each vertex.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]),"create a planar triangle");

check(mesh.setSkin(0,2,[1.0,1.0,0.0,0.5,0.5,0.0]),"assign intentionally unnormalized influences");
float values[6];
check(mesh.exportWeights(0,values),"read the normalized weights");
check(values[0]==0.5 && values[1]==0.5 && values[3]==1 && values[4]==1,"verify the result");
<<< "result",values[0],values[1],values[3],values[4] >>>;
