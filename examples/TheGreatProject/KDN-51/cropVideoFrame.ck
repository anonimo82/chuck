// KDN-51.05: crop Video Frame.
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
check(result.crop(2,3,1,1),"crop to the marked pixel");
<<< "cropped width and red",result.width(),result.pixelAt(0,0,0) >>>;
