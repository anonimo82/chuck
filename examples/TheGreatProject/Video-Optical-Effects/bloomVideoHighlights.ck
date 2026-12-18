// KDN-50.02: bloom Video Highlights.
@import "../../../tools/multimedia/video/VideoFrameEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage source, result;
check(source.create(7,7) && source.fill(32,32,32,255) &&
      source.fillRect(3,3,1,1,200,200,200,255),"create a bright impulse");
check(VideoFrameEffects.optics(source,result,null,1,2,1,[3.0,3.0,2.0,1.0,1.0,1.0,0.1]),"apply optical effect");
<<< "center and corner red",result.pixelAt(3,3,0),result.pixelAt(0,0,0) >>>;
