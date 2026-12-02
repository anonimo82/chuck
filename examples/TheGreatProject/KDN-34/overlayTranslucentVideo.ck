// KDN-34.02: overlay Translucent Video.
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
check(result.copyFrom(red,1) && VideoFrameComposite.overlay(result,blue,1,1,2,2,0.5,0),
      "overlay at half opacity");
<<< "blue outside and inside overlay",result.pixelAt(0,0,2),result.pixelAt(1,1,2) >>>;
