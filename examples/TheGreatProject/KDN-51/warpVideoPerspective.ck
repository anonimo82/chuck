// KDN-51.06: warp Video Perspective.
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
check(result.warpMatrix(7,7,[1.0,0.0,0.0,0.0,1.0,0.0,0.2,0.0,1.0],0,0),"use a projective denominator");
<<< "red at mapped coordinate",result.pixelAt(3,5,0) >>>;
