// KDN-51.03: translate Video With Offsets.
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
check(VideoFrameComposite.transform(source,result,1,-1,0,1),"map the source into a new frame");
<<< "red at predicted coordinates",result.pixelAt(3,2,0) >>>;
