// KDN-43.04: grade Video Lift Gamma Gain.
@import "../../../tools/multimedia/video/VideoFrameEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage source, result;
check(source.create(7,7) && source.fill(128,64,32,255),"create a colored source frame");
check(VideoFrameColor.liftGammaGain(source,result,null,@(0,0,0),@(1,1,1),@(0.5,1,2)),
      "halve red gain and double blue gain");
<<< "RGB", result.pixelAt(0,0,0), result.pixelAt(0,0,1), result.pixelAt(0,0,2) >>>;
