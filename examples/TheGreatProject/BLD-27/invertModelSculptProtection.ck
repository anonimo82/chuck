// BLD-27.04: swap protected and unprotected vertices.
@import "../../../tools/multimedia/model/ModelSculptMask.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source;
check(source.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0],[0,1,2,0,2,3]),"create a two-triangle square");
[1.0,0.25,0.0,1.0] @=> float protection[];
check(ModelSculptMask.invert(protection),"complement each protection weight");
check(protection[0]==0 && protection[1]==0.75 && protection[2]==1,"verify the result");
<<< "result",protection[0],protection[1],protection[2] >>>;
