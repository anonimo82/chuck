// KDN-50.04: offset Video Color Channels.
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
check(VideoFrameEffects.aberration(source,result,1),"shift red and blue in opposite directions");
<<< "left red and right blue",result.pixelAt(2,3,0),result.pixelAt(4,3,2) >>>;
