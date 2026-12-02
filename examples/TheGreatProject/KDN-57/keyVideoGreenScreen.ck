// KDN-57.01: key Video Green Screen.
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
check(source.fill(0,255,0,128) && source.setPixel(3,3,224,224,224,128),"create green and gray samples");
check(VideoFrameMatte.key(source,result,1,0,255,0,0.1,0.2,0),"apply a keyed matte");
<<< "alpha in green and gray samples",result.pixelAt(0,0,3),result.pixelAt(3,3,3) >>>;
