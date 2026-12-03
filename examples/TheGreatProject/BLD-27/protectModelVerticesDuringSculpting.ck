// BLD-27.02: preserve masked vertices while applying a draw stroke.
@import "../../../tools/multimedia/model/ModelSculptMask.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0],[0,1,2,0,2,3]),"create a two-triangle square");
[1.0,0.5,0.0,1.0] @=> float protection[];
check(ModelSculptMask.sculpt(mesh,source,0,protection,0,@(0,0,0),4,2,@(0,0,1),0),"sculpt with per-vertex protection");
check(mesh.vertexAt(0,0,2)==0 && mesh.vertexAt(0,1,2)==0.5 && mesh.vertexAt(0,2,2)>0,"verify the result");
<<< "result",mesh.vertexAt(0,0,2),mesh.vertexAt(0,1,2),mesh.vertexAt(0,2,2) >>>;
