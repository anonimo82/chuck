// KDN-41.03: boost Video Frame Vibrance.
@import "../../../tools/multimedia/video/VideoFrameEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage source, result;
check(source.create(7,7) && source.fill(128,64,32,255),"create a colored source frame");
check(VideoFrameColor.chroma(source,result,null,0,1,0.5),"adjust chroma in a separate frame");
<<< "RGB", result.pixelAt(0,0,0), result.pixelAt(0,0,1), result.pixelAt(0,0,2) >>>;
