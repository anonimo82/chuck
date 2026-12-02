// KDN-32.03: wipe Video With Diamond.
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
check(VideoFrameComposite.transition(red,blue,null,3,0.5,0,0,result),"reveal blue with a wipe");
<<< "blue at two test positions",result.pixelAt(2,0,2),result.pixelAt(0,0,2) >>>;
