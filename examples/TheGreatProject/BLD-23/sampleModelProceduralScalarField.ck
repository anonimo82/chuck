// BLD-23.04: sample a continuous scalar field across a mesh.
@import "../../../tools/multimedia/model/ModelProceduralField.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

class HeightRamp extends ModelProceduralField {
    fun float value(vec3 point) { return point.z*0.5; }
}
Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,2.0,0.0,1.0,0.0,2.0,2.0],[0,1,2]),"place three vertices at distinct elevations");
HeightRamp ramp;
float levels[3];
check(ramp.sample(mesh,0,levels),"sample height in mesh-local units");
check(levels[0]==0 && levels[1]==0.5 && levels[2]==1,"verify the result");
<<< "result",levels[0],levels[1],levels[2] >>>;
