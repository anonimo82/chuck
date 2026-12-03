// KDN-35.02: blend Video By Subtraction.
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
check(red.fill(160,80,40,255) && blue.fill(64,96,128,255) &&
      result.copyFrom(red,1) && VideoFrameComposite.overlay(result,blue,0,0,5,5,1,8),
      "combine the frames with blend mode 8");
<<< "output RGB",result.pixelAt(0,0,0),result.pixelAt(0,0,1),result.pixelAt(0,0,2) >>>;
