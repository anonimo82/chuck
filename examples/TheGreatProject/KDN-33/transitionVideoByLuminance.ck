// KDN-33.01: transition Video By Luminance.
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
RasterImage matte;
check(matte.create(5,5) && matte.fill(0,0,0,255) &&
      matte.fillRect(1,0,1,5,128,128,128,255) &&
      matte.fillRect(2,0,3,5,255,255,255,255),"make a three-zone mask");
check(VideoFrameComposite.transition(red,blue,matte,4,0.4,0,0.15,result),"apply the mask");
<<< "blue channel under three pixels",result.pixelAt(0,0,2),result.pixelAt(1,0,2),result.pixelAt(2,0,2) >>>;
