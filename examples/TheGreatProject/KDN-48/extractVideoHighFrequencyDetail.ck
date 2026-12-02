// KDN-48.03: extract Video High Frequency Detail.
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
check(VideoFrameEffects.detail(source,result,null,2,1,1,1),"filter frame detail");
<<< "center red before and after",source.pixelAt(3,3,0),result.pixelAt(3,3,0) >>>;
