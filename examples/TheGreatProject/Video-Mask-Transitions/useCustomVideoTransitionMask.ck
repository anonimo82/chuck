// KDN-33.02: use Custom Video Transition Mask.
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
check(matte.fillRect(0,0,1,1,255,255,255,255),"paint an extra white mask pixel");
check(VideoFrameComposite.transition(red,blue,matte,5,0,0,0,result),"apply the mask");
<<< "blue channel under three pixels",result.pixelAt(0,0,2),result.pixelAt(1,0,2),result.pixelAt(2,0,2) >>>;
