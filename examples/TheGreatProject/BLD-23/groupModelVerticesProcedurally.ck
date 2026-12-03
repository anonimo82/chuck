// BLD-23.05: derive a group of affected vertices from a coordinate predicate.
@import "../../../tools/multimedia/model/ModelProceduralField.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


class AffectedGroup extends ModelProceduralField {
    fun float value(vec3 point) { return 1.0; }
    fun int includes(vec3 point) { return point.y==0.0; }
}
Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],[0,1,2]),"create a planar triangle");
AffectedGroup group;
float membership[3];
check(group.sample(mesh,0,membership),"mark vertices on the X axis");
check(membership[0]==1 && membership[1]==1 && membership[2]==0,"verify the result");
<<< "result",membership[0],membership[1],membership[2] >>>;
