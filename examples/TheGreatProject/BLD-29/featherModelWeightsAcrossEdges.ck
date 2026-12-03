// BLD-29.05: smooth bone weights toward the neighboring vertices.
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
check(ModelWeightPaint.feather(mesh,0,1.0),"blend all weights with the edge neighbor means");
check(mesh.exportWeights(0,values),"read the resulting skin weights");
check(values[0]==0.5 && values[1]==0.5 && values[2]==1 && values[3]==0,"verify the result");
<<< "result",values[0],values[1],values[2],values[3] >>>;
