// BLD-29.03: blend existing and target weights by vertex coverage.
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
check(ModelWeightPaint.blend(mesh,0,[0.0,1.0,1.0,0.0,0.0,1.0],[0.25,0.5,0.0]),"blend toward a target bone assignment");
check(mesh.exportWeights(0,values),"read the resulting skin weights");
check(values[0]==0.75 && values[1]==0.25 && values[2]==0.5 && values[3]==0.5,"verify the result");
<<< "result",values[0],values[1],values[2],values[3] >>>;
