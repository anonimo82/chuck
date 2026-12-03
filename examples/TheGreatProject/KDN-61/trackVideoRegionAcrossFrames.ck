// KDN-61.02: track Video Region Across Frames.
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
RasterImage moved;
VideoFrameMotion motion;
int delta[2];
check(source.setPixel(3,3,233,45,24,255) && motion.start(source,2,2,3,3,2),"initialize region tracker");
check(VideoFrameComposite.transform(source,moved,1,-1,0,1) && motion.track(moved,delta),"track the shifted frame");
<<< "first interframe displacement",delta[0],delta[1] >>>;
check(VideoFrameComposite.transform(source,moved,2,0,0,1) && motion.track(moved,delta),"track from the previous location");
<<< "second interframe displacement",delta[0],delta[1] >>>;
