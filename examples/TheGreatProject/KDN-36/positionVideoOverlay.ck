// KDN-36.02: position Video Overlay.
@import "../../../tools/multimedia/video/VideoTimelineComposite.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage red, blue, result;
check(red.create(5,5) && red.fill(255,0,0,255) && blue.create(5,5) &&
      blue.fill(0,0,255,255),"create two frames");
check(result.copyFrom(red,1) && VideoFrameComposite.overlay(result,blue,2,3,2,2,1,0),"place blue at x=2 y=3");
<<< "blue outside and inside",result.pixelAt(0,0,2),result.pixelAt(2,3,2) >>>;
