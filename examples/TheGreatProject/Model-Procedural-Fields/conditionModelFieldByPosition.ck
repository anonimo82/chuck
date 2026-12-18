// BLD-23.06: limit field processing to the vertices satisfying a condition.
@import "../../../tools/multimedia/model/ModelProceduralField.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


class ConditionalField extends ModelProceduralField {
    fun float value(vec3 point) { return 0.75; }
    fun int includes(vec3 point) { return point.x>0.0; }
}
Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],[0,1,2]),"create a planar triangle");
ConditionalField selector;
Model3D result;
check(selector.apply(mesh,0,result,@(0,0,1),@(0,0,0,1),@(1,1,1,1)),"move only vertices with strictly positive X");
check(result.vertexAt(0,0,2)==0 && result.vertexAt(0,1,2)==0.75 && result.vertexAt(0,2,2)==0,"verify the result");
<<< "result",result.vertexAt(0,0,2),result.vertexAt(0,1,2) >>>;
