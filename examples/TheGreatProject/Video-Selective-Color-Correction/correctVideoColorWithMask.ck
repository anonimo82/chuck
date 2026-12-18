// KDN-45.02: correct Video Color With Mask.
@import "../../../tools/multimedia/video/VideoFrameEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage source,result;
check(source.create(2,1) && source.fill(255,0,0,255),"create two red pixels");
check(VideoFrameColor.colorRange(source,result,[1.0,0.0],[1.0,0.0,0.0,0.0,0.0,1.0,0.05]),
      "correct the left pixel only");
<<< "blue channel left and right",result.pixelAt(0,0,2),result.pixelAt(1,0,2) >>>;
