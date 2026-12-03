// BLD-38.01: set a camera field of view from film height and focal length.
@import "../../../tools/multimedia/model/ModelSceneOptics.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GCamera camera;
check(ModelSceneOptics.perspective(camera,24,12,0.125,32),"configure focal length and clip planes");
check(Math.fabs(camera.fov()-pi/2)<0.0001 && camera.clipNear()==0.125,"verify the result");
<<< "result",camera.fov(),camera.clipNear(),camera.clipFar() >>>;
