// BLD-29.01: paint half influence for a selected bone.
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
check(ModelWeightPaint.paint(mesh,0,1,[0.5,0.0,0.0]),"paint only the first vertex");
check(mesh.exportWeights(0,values),"read the resulting skin weights");
check(values[0]==0.5 && values[1]==0.5 && values[2]==0,"verify the result");
<<< "result",values[0],values[1],values[2] >>>;
