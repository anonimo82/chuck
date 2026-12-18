// KDN-51.04: reflect Video Horizontally.
@import "../../../tools/multimedia/video/VideoFrameHistory.ck";
@import "../../../tools/multimedia/video/VideoFrameMotion.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage source, result;
check(source.create(7,7) && source.fill(0,0,0,255) &&
      source.setPixel(2,3,200,30,10,255),"make a test frame");
check(result.copyFrom(source,1),"stage a copy");
check(result.warpMatrix(7,7,[-1.0,0.0,6.0,0.0,1.0,0.0,0.0,0.0,1.0],0,0),"reflect around the center");
<<< "red at reflected coordinate",result.pixelAt(4,3,0) >>>;
