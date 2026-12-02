// KDN-49.03: denoise Video Frame.
@import "../../../tools/multimedia/video/VideoFrameEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage source, result;
check(source.create(7,7) && source.fill(32,32,32,255) &&
      source.fillRect(3,3,1,1,200,200,200,255),"create a bright impulse");
check(VideoFrameEffects.noise(source,result,null,2,0,1),"process video noise");
<<< "RGB", result.pixelAt(3,3,0), result.pixelAt(3,3,1), result.pixelAt(3,3,2) >>>;
