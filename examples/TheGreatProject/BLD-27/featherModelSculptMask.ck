// BLD-27.05: smooth vertex protection along mesh edges.
@import "../../../tools/multimedia/model/ModelSculptMask.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source;
check(source.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0],[0,1,2,0,2,3]),"create a two-triangle square");
[0.0,0.0,0.0,1.0] @=> float protection[];
check(ModelSculptMask.feather(source,0,protection,1.0),"average neighbor weights across the mesh");
check(protection[0]>0 && protection[0]<1 && protection[3]==0,"verify the result");
<<< "result",protection[0],protection[3] >>>;
