// BLD-38.04: use scene depth to blur pixels farther from focus.
@import "../../../tools/multimedia/model/ModelSceneOptics.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[0,0,0,255,255,0,0,255,0,0,0,255]),"prepare a bright distant sample");
check(ModelSceneOptics.depthOfField(image,[1.0,2.0,2.0],1.0,1.0,2),"focus at one scene unit");
check(image.pixelAt(0,0,0)==0 && image.pixelAt(1,0,0)>0 && image.pixelAt(1,0,0)<255,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(1,0,0) >>>;
