// BLD-38.02: set an orthographic camera with fixed scene height.
@import "../../../tools/multimedia/model/ModelSceneOptics.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GCamera camera;
check(ModelSceneOptics.orthographic(camera,3,0.5,16),"configure orthographic view size and clip planes");
check(camera.mode()==GCamera.ORTHOGRAPHIC && camera.viewSize()==3 && camera.clipFar()==16,"verify the result");
<<< "result",camera.viewSize(),camera.clipNear(),camera.clipFar() >>>;
