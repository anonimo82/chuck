// KDN-34.01: crossfade Transparent Video.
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
check(red.fill(255,0,0,0) && VideoFrameComposite.transition(red,blue,null,0,0.5,0,0,result),
      "crossfade from a transparent frame");
<<< "premultiplied red, blue and resulting alpha",result.pixelAt(0,0,0),result.pixelAt(0,0,2),result.pixelAt(0,0,3) >>>;
