// KDN-55.03: deflicker Video Frames.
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
check(history.deflicker(bright,result,0.5,1) && history.deflicker(dark,result,0.5,1),"smooth alternating brightness");
<<< "red after dark input",result.pixelAt(0,0,0) >>>;
