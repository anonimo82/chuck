// BLD-45.03: evaluate a parameterized driver function using shared variables.
@import "../../../tools/multimedia/model/ModelCurveDriver.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

fun float translation(float distance, float duration, float elapsed) {
    return distance*Math.min(1.0,elapsed/duration);
}
Model3D mesh;
check(mesh.createBox(1,1,1),"create a generated model");
6.0=>float distance;
2.0=>float duration;
mesh.z(translation(distance,duration,0.5));
check(mesh.z()==1.5,"verify the sampled values");
<<< "result",distance,duration,mesh.z() >>>;
