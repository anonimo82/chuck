// KDN-36.01: resize Video Overlay Source.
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
check(blue.resize(3,2) && result.copyFrom(red,1) &&
      VideoFrameComposite.overlay(result,blue,0,0,blue.width(),blue.height(),1,0),"resize then overlay");
<<< "source width and blue outside",blue.width(),result.pixelAt(4,4,2) >>>;
