// BLD-23.02: evaluate a custom scalar function at each vertex.
@import "../../../tools/multimedia/model/ModelProceduralField.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

class Slope extends ModelProceduralField {
    fun float value(vec3 point) { return point.x*0.5; }
}
Slope slope;
Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],[0,1,2]),"create a planar triangle");

float weights[3];
check(slope.sample(mesh,0,weights),"evaluate the custom X slope");
check(weights[0]==0 && weights[1]==1 && weights[2]==0,"verify the result");
<<< "result",weights[0],weights[1],weights[2] >>>;
