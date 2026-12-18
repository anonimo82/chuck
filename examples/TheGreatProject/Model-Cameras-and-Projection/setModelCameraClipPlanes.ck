// BLD-38.06: set near and far clipping distances for a camera.
@import "../../../tools/multimedia/model/ModelSceneOptics.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GCamera camera;
check(ModelSceneOptics.perspective(camera,24,35,0.25,80),"assign a valid clip range");
check(camera.clipNear()==0.25 && camera.clipFar()==80 && !ModelSceneOptics.perspective(camera,24,35,80,0.25),"verify the result");
<<< "result",camera.clipNear(),camera.clipFar() >>>;
