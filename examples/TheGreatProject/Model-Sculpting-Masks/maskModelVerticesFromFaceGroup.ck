// BLD-27.03: turn selected face indices into a vertex protection mask.
@import "../../../tools/multimedia/model/ModelSculptMask.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source;
check(source.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0],[0,1,2,0,2,3]),"create a two-triangle square");
float protection[4];
check(ModelSculptMask.fromFaces(source,0,[0],protection),"protect vertices incident to the first face");
check(protection[0]==1 && protection[2]==1 && protection[3]==0,"verify the result");
<<< "result",protection[0],protection[2],protection[3] >>>;
