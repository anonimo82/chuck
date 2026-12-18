// KDN-32.04: set Video Wipe Direction.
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
check(VideoFrameComposite.transition(red,blue,null,1,0.4,90,0,result),"reveal blue with a wipe");
<<< "blue at two test positions",result.pixelAt(4,0,2),result.pixelAt(0,4,2) >>>;
