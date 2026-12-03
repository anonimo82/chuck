// BLD-38.05: compare the field of view of two focal lengths.
@import "../../../tools/multimedia/model/ModelSceneOptics.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GCamera wide,telephoto;
check(ModelSceneOptics.perspective(wide,24,24,0.1,50) &&
      ModelSceneOptics.perspective(telephoto,24,72,0.1,50),"use the same sensor with two focal lengths");
check(wide.fov()>telephoto.fov() && telephoto.fov()>0,"verify the result");
<<< "result",wide.fov(),telephoto.fov() >>>;
