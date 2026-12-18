// KDN-55.01: reconstruct Video Scanlines.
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
check(source.fill(20,20,20,255) && source.setPixel(2,3,200,200,200,255),"make one bright odd scanline sample");
check(result.copyFrom(source,1),"stage image");
check(result.filterDetail(VideoFrameColor.coverage(source,null),3,1,1.0),"interpolate missing scanline");
<<< "odd scanline sample before and after",source.pixelAt(2,3,0),result.pixelAt(2,3,0) >>>;
