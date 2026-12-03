// BLD-29.04: transfer weights through an explicit vertex correspondence.
@import "../../../tools/multimedia/model/ModelWeightPaint.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]),"create a planar triangle");
check(mesh.setSkin(0,2,[1.0,0.0,0.0,1.0,1.0,0.0]),"create a two-bone weight map");
float values[6];

Model3D destination;
check(destination.copyFrom(mesh) && ModelWeightPaint.transfer(destination,0,mesh,0,[1,0,2]),"remap weights from source vertex order");
check(destination.exportWeights(0,values),"read the destination influences");
check(values[0]==0 && values[1]==1 && values[2]==1 && values[3]==0,"verify the result");
<<< "result",values[0],values[1],values[2],values[3] >>>;
