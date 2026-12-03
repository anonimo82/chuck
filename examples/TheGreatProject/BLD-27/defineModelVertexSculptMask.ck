// BLD-27.01: assign explicit protection to individual vertices.
@import "../../../tools/multimedia/model/ModelSculptMask.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source;
check(source.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0],[0,1,2,0,2,3]),"create a two-triangle square");
[1.0,0.5,0.0,1.0] @=> float protection[];
check(ModelSculptMask.valid(protection) && protection.size()==source.meshVertices(0),"validate one protection value per vertex");
<<< "protected, partial and unprotected values",protection[0],protection[1],protection[2] >>>;
