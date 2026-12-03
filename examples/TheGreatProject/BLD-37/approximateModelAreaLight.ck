// BLD-37.04: approximate an area emitter with a weighted point-light grid.
@import "../../../tools/multimedia/model/ModelSceneOptics.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

GScene scene;
ModelSceneOptics.areaGrid(2,4,2,2,@(1,0.9,0.8),8,10) @=> GGen emitter;
check(emitter!=null && emitter.numChildren()==4,"create a two-by-two emitter grid");
emitter --> scene;
emitter.child() $ GPointLight @=> GPointLight sampleLight;
check(emitter.parent()==scene && sampleLight.intensity()==2,"verify the result");
<<< "result",emitter.numChildren(),sampleLight.intensity() >>>;
