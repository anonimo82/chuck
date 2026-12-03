// KDN-54.03: strobe Video Frames.
@import "../../../tools/multimedia/video/VideoFrameHistory.ck";
@import "../../../tools/multimedia/video/VideoFrameMotion.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VideoFrameHistory history;
RasterImage dark, bright, result;
check(dark.create(1,1) && dark.fill(0,0,0,255) &&
      bright.create(1,1) && bright.fill(240,240,240,255),"make two single-pixel frames");
check(history.process(bright,result,2,2,0),"seed the history with the bright frame");
repeat(3) {
    check(history.process(dark,result,2,2,0),"process a dark frame");
    <<< "result red",result.pixelAt(0,0,0) >>>;
}
